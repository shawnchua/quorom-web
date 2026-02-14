class CommentPolicy < ApplicationPolicy
  def index?
    worker.present? || user.present?
  end

  def show?
    return false unless same_organization?
    return true if user&.super_admin? || user&.org_admin?
    return true if worker&.admin? || worker&.operator?
    # Executor and viewer can see comments on tasks they can see
    worker && record.task.assignee_worker_id == worker.id
  end

  def create?
    return false unless same_organization?
    return true if user&.super_admin? || user&.org_admin?
    # Workers can comment on tasks they can see
    worker.present?
  end

  def update?
    return false unless same_organization?
    return true if user&.super_admin? || user&.org_admin?
    return true if worker&.admin?
    # Only author can update their own comment
    worker && record.worker_id == worker.id
  end

  def destroy?
    update?
  end

  class Scope < Scope
    def resolve
      base_scope = scope.joins(:task).where(tasks: { organization_id: current_organization_id })

      if user&.super_admin? || user&.org_admin?
        base_scope
      elsif worker&.admin?
        base_scope
      elsif worker&.operator?
        base_scope
      elsif worker
        # Executors and viewers see comments on their assigned tasks
        base_scope.where(tasks: { assignee_worker_id: worker.id })
      else
        scope.none
      end
    end

    private

    def current_organization_id
      worker&.organization_id || user&.organization_id
    end
  end
end

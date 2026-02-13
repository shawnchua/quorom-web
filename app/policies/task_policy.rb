class TaskPolicy < ApplicationPolicy
  def index?
    worker.present? || user.present?
  end

  def show?
    return false unless same_organization?
    return true if user&.super_admin? || user&.org_admin?
    return true if worker&.admin?
    # Operator can see tasks they created or tasks assigned to workers they manage
    return true if worker&.operator?
    # Executor and viewer can only see their own assigned tasks
    worker && record.assignee_worker_id == worker.id
  end

  def create?
    return false unless same_organization?
    return true if user&.super_admin? || user&.org_admin?
    # Workers can create tasks based on their role
    worker&.can_assign_tasks?
  end

  def update?
    return false unless same_organization?
    return true if user&.super_admin? || user&.org_admin?
    return true if worker&.admin?
    # Operator can update tasks they created
    return true if worker&.operator? && record.creator_worker_id == worker.id
    # Executor can update assigned tasks
    worker && record.assignee_worker_id == worker.id
  end

  def destroy?
    return false unless same_organization?
    return true if user&.super_admin?
    return true if worker&.admin?
    # Only creator can delete their own tasks
    worker && record.creator_worker_id == worker.id
  end

  def assign?
    return false unless same_organization?
    return true if user&.super_admin? || user&.org_admin?
    return true if worker&.admin?
    # Operator can assign to executors/viewers
    worker&.operator?
  end

  def start?
    update?
  end

  def complete?
    update?
  end

  def fail?
    update?
  end

  class Scope < Scope
    def resolve
      base_scope = scope.where(organization_id: current_organization_id)

      if user&.super_admin? || user&.org_admin?
        base_scope
      elsif worker&.admin?
        base_scope
      elsif worker&.operator?
        # Operators see all tasks in organization
        base_scope
      elsif worker
        # Executors and viewers see only assigned tasks
        base_scope.where(assignee_worker_id: worker.id)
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

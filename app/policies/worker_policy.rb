class WorkerPolicy < ApplicationPolicy
  def index?
    # Workers can see other workers in their organization
    worker.present? || user.present?
  end

  def show?
    return false unless same_organization?
    # Workers can see themselves
    return true if worker && record.id == worker.id
    # Admins can see all workers
    return true if worker&.admin? || user&.super_admin?
    # Operators can see executors and viewers
    return true if worker&.operator? && (record.executor? || record.viewer?)
    # Workers can see workers they might assign to
    worker&.can_assign_to?(record)
  end

  def create?
    return true if user&.super_admin?
    worker&.admin? && same_organization?
  end

  def update?
    return false unless same_organization?
    return true if user&.super_admin?
    return true if worker&.admin?
    # Workers can update themselves
    worker && record.id == worker.id
  end

  def destroy?
    return false unless same_organization?
    return true if user&.super_admin?
    worker&.admin?
  end

  def generate_api_key?
    return false unless same_organization?
    return true if user&.super_admin? || user&.org_admin?
    worker&.admin?
  end

  def activities?
    show?
  end

  class Scope < Scope
    def resolve
      base_scope = scope.where(organization_id: current_organization_id)

      if user&.super_admin?
        base_scope
      elsif worker&.admin?
        base_scope
      elsif worker&.operator?
        # Operators see themselves, executors, and viewers
        base_scope.where(role: %w[executor viewer]).or(base_scope.where(id: worker.id))
      else
        # Executors and viewers only see workers they might interact with
        base_scope.where(role: %w[viewer]).or(base_scope.where(id: worker.id))
      end
    end

    private

    def current_organization_id
      worker&.organization_id || user&.organization_id
    end
  end
end

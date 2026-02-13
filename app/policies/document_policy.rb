class DocumentPolicy < ApplicationPolicy
  def index?
    worker.present? || user.present?
  end

  def show?
    return false unless same_organization?
    return true if user&.super_admin? || user&.org_admin?
    return true if worker&.admin?
    # Workers can see documents in their organization
    # Could add more restrictions based on document type
    true
  end

  def create?
    return false unless same_organization?
    return true if user&.super_admin? || user&.org_admin?
    worker.present?
  end

  def update?
    return false unless same_organization?
    return true if user&.super_admin? || user&.org_admin?
    return true if worker&.admin?
    # Workers can update their own documents
    worker && record.worker_id == worker.id
  end

  def destroy?
    return false unless same_organization?
    return true if user&.super_admin?
    return true if worker&.admin?
    # Workers can delete their own documents
    worker && record.worker_id == worker.id
  end

  def raw?
    show?
  end

  def export?
    show?
  end

  class Scope < Scope
    def resolve
      base_scope = scope.where(organization_id: current_organization_id)

      if user&.super_admin? || user&.org_admin?
        base_scope
      elsif worker
        base_scope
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

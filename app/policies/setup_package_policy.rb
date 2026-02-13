class SetupPackagePolicy < ApplicationPolicy
  def index?
    return true if user&.super_admin?
    worker&.admin? || user&.org_admin?
  end

  def show?
    return false unless same_organization?
    return true if user&.super_admin?
    worker&.admin? || user&.org_admin?
  end

  def create?
    return false unless same_organization?
    return true if user&.super_admin?
    worker&.admin? || user&.org_admin?
  end

  def update?
    return false unless same_organization?
    return true if user&.super_admin?
    worker&.admin? || user&.org_admin?
  end

  def destroy?
    return false unless same_organization?
    return true if user&.super_admin?
    worker&.admin? || user&.org_admin?
  end

  def download?
    return false unless same_organization?
    return true if user&.super_admin?
    worker&.admin? || user&.org_admin?
  end

  def config?
    true # Available for setup scripts
  end

  def register?
    true # Open endpoint for new worker registration
  end

  class Scope < Scope
    def resolve
      if user&.super_admin?
        scope.all
      elsif worker
        scope.where(organization_id: worker.organization_id)
      elsif user
        scope.where(organization_id: user.organization_id)
      else
        scope.none
      end
    end
  end

  private

  def same_organization?
    org_id = worker&.organization_id || user&.organization_id
    record.organization_id == org_id
  end
end

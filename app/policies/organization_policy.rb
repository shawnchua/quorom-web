class OrganizationPolicy < ApplicationPolicy
  def index?
    user&.super_admin?
  end

  def show?
    return true if user&.super_admin?
    return worker&.organization_id == record.id if worker
    return user&.organization_id == record.id if user
    false
  end

  def create?
    user&.super_admin?
  end

  def update?
    return true if user&.super_admin?
    user&.org_admin? && same_organization?
  end

  def destroy?
    user&.super_admin?
  end

  class Scope < Scope
    def resolve
      if user&.super_admin?
        scope.all
      elsif user
        scope.where(id: user.organization_id)
      elsif worker
        scope.where(id: worker.organization_id)
      else
        scope.none
      end
    end
  end
end

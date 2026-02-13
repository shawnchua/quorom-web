class ActivityPolicy < ApplicationPolicy
  def index?
    # All authenticated users/workers can see activities in their organization
    worker.present? || user.present?
  end

  def show?
    return false unless same_organization?
    true
  end

  def create?
    # Activities are auto-created by system
    false
  end

  def update?
    false
  end

  def destroy?
    false
  end

  class Scope < Scope
    def resolve
      if worker
        scope.where(organization_id: worker.organization_id)
      elsif user
        scope.where(organization_id: user.organization_id)
      else
        scope.none
      end
    end
  end
end

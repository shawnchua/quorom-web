class TemplatePolicy < ApplicationPolicy
  def index?
    worker.present? || user.present?
  end

  def show?
    return true if record.is_public?
    return false unless same_organization?
    return true if user&.super_admin? || user&.org_admin?
    worker.present?
  end

  def create?
    return true if user&.super_admin?
    worker&.admin? || user&.org_admin?
  end

  def update?
    return false if record.is_public? && !user&.super_admin?
    return false unless same_organization?
    return true if user&.super_admin?
    worker&.admin?
  end

  def destroy?
    return false if record.is_public? && !user&.super_admin?
    return false unless same_organization?
    return true if user&.super_admin?
    worker&.admin?
  end

  def fork?
    return true if record.is_public?
    return false unless same_organization?
    true
  end

  def public_templates?
    true
  end

  class Scope < Scope
    def resolve
      if user&.super_admin?
        scope.all
      elsif worker
        # Workers see public templates + their org's private templates
        scope.where(is_public: true)
             .or(scope.where(organization_id: worker.organization_id))
      elsif user
        scope.where(is_public: true)
             .or(scope.where(organization_id: user.organization_id))
      else
        scope.where(is_public: true)
      end
    end
  end

  private

  def same_organization?
    return true if record.is_public?
    return false unless record.organization_id.present?

    org_id = worker&.organization_id || user&.organization_id
    record.organization_id == org_id
  end
end

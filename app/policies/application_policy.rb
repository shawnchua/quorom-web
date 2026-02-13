class ApplicationPolicy
  attr_reader :worker, :user, :record

  def initialize(context, record)
    @record = record

    if context.is_a?(Worker)
      @worker = context
      @user = nil
    elsif context.is_a?(User)
      @user = context
      @worker = nil
    else
      # Context hash with both
      @worker = context[:worker]
      @user = context[:user]
    end
  end

  def index?
    false
  end

  def show?
    false
  end

  def create?
    false
  end

  def new?
    create?
  end

  def update?
    false
  end

  def edit?
    update?
  end

  def destroy?
    false
  end

  class Scope
    def initialize(context, scope)
      @scope = scope

      if context.is_a?(Worker)
        @worker = context
        @user = nil
      elsif context.is_a?(User)
        @user = context
        @worker = nil
      else
        @worker = context[:worker]
        @user = context[:user]
      end
    end

    def resolve
      scope.none
    end

    private

    attr_reader :worker, :user, :scope
  end

  private

  def admin?
    worker&.admin? || user&.super_admin?
  end

  def same_organization?
    return false unless record.respond_to?(:organization_id)

    org_id = worker&.organization_id || user&.organization_id
    record.organization_id == org_id
  end
end

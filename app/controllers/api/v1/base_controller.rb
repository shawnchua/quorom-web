class Api::V1::BaseController < ApplicationController
  # API-specific configuration
  respond_to :json

  protected

  def serialize(resource, serializer_class, options = {})
    serializer_class.new(resource, options).serializable_hash
  end

  def serialize_collection(collection, serializer_class, options = {})
    serializer_class.new(collection, options.merge(is_collection: true)).serializable_hash
  end

  def render_json(resource, serializer_class, status: :ok, options: {})
    render json: serialize(resource, serializer_class, options), status: status
  end

  def render_collection(collection, serializer_class, status: :ok, options: {}, meta: {})
    data = serialize_collection(collection, serializer_class, options)
    data[:meta] = meta if meta.present?
    render json: data, status: status
  end

  def render_errors(resource, status: :unprocessable_entity)
    render json: { errors: resource.errors.full_messages }, status: status
  end
end

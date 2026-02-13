class JwtService
  SECRET_KEY = Rails.application.credentials.secret_key_base.to_s
  ALGORITHM = "HS256"
  DEFAULT_EXPIRATION = 24.hours

  class << self
    def encode(payload, exp = DEFAULT_EXPIRATION.from_now)
      payload[:exp] = exp.to_i
      JWT.encode(payload, SECRET_KEY, ALGORITHM)
    end

    def decode(token)
      decoded = JWT.decode(token, SECRET_KEY, true, { algorithm: ALGORITHM })
      HashWithIndifferentAccess.new(decoded[0])
    rescue JWT::ExpiredSignature
      nil
    rescue JWT::DecodeError
      nil
    end

    def refresh(token)
      decoded = decode(token)
      return nil if decoded.nil?

      # Remove exp from payload before re-encoding
      payload = decoded.except(:exp, "exp")
      encode(payload)
    end

    def valid?(token)
      decode(token).present?
    end

    def expiration_time
      DEFAULT_EXPIRATION.from_now.to_i
    end
  end
end

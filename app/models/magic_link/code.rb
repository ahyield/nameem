class MagicLink
  module Code
    ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ".freeze # Base32 without O, I, L, U

    def self.generate
      Array.new(6) { ALPHABET[SecureRandom.random_number(ALPHABET.length)] }.join
    end

    def self.sanitize(code)
      code.upcase.tr("OIL", "011")
    end

    def self.encrypt(code)
      encryptor.encrypt_and_sign(code)
    end

    # Nil for anything we didn't encrypt
    def self.decrypt(encrypted)
      encryptor.decrypt_and_verify(encrypted)
    rescue ActiveSupport::MessageEncryptor::InvalidMessage
      nil
    end

    def self.encryptor
      key = Rails.application.key_generator.generate_key("magic link codes", ActiveSupport::MessageEncryptor.key_len)
      ActiveSupport::MessageEncryptor.new(key)
    end
    private_class_method :encryptor
  end
end

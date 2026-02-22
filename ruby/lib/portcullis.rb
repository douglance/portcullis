require 'digest/sha1'

module Portcullis
  def self.get_port(dir = Dir.pwd, min: 3000, max: 9999)
    hex = Digest::SHA1.hexdigest(dir)[0, 4]
    (hex.to_i(16) % (max - min + 1)) + min
  end
end

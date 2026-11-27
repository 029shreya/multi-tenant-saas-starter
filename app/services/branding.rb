module Branding
  def self.name
    ENV.fetch("BRAND_NAME", "Workroom")
  end
end

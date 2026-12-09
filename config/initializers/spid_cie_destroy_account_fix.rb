# config/initializers/spid_cie_destroy_account_fix.rb
Rails.application.config.to_prepare do
  Decidim::DestroyAccount.class_eval do
    def initialize(form, user = nil)
      @form = form
      @user = user || form&.current_user
    end
  end
end

# frozen_string_literal: true

require "capybara/selenium/driver"
require "capybara/selenium/driver_specializations/chrome_driver"

module CapybaraChromeResetPatch
  def reset!
    return unless @browser

    switch_to_window(window_handles.first)
    window_handles.slice(1..).each { |win| close_window(win) }
    return super if chromedriver_version < 73

    timer = Capybara::Helpers.timer(expire_in: 10)
    begin
      clear_storage
      @browser.navigate.to("about:blank")
      wait_for_empty_page(timer)
    rescue *unhandled_alert_errors
      accept_unhandled_reset_alert
      retry
    end

    begin
      execute_cdp("Storage.clearDataForOrigin", origin: "*", storageTypes: storage_types_to_clear)
    rescue Selenium::WebDriver::Error::InvalidArgumentError
      delete_all_cookies
    end
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeResetPatch)

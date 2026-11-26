# HellostakeCom/Account.rb
# HellostakeCom::Account

require 'selenium-webdriver'
require 'webaccount'

module HellostakeCom
  class Account < WebAccount
    PAGE_IDS = {
      login_page_url: 'https://trading.hellostake.com/auth/login',
      login_page_username_field_selector: nil,
      login_page_password_field_selector: nil,
      login_page_submit_button_selector: nil,
      logout_button_selector: nil,
      logged_out_xpath: '//input[@type="email"]'
    }

    def initialize(username: nil, password: nil, otp: nil, headless: true)
      super(
        username: username, password: password,
        login_page_url: PAGE_IDS[:login_page_url],
        login_page_username_field_selector: PAGE_IDS[:login_page_username_field_selector],
        login_page_password_field_selector: PAGE_IDS[:login_page_password_field_selector],
        login_page_submit_button_selector: PAGE_IDS[:login_page_submit_button_selector],
        logout_button_selector: PAGE_IDS[:logout_button_selector],
        logged_out_selector: {xpath: PAGE_IDS[:logged_out_xpath]},
      )
      @otp = otp
      @headless = headless
    end

    def login(username: nil, password: nil, otp: nil)
      @logged_in = false
      username ||= self.username
      password ||= self.password
      otp ||= @otp
      driver.attempt do
        get_login_page
        enter_username(username)
        enter_password(password)
        login_page_submit_button.click
        enter_otp(otp)
      end
      @logged_in = driver_wait.until do
        driver.element_present?(:xpath, account_profile_link_xpath)
      end
    end
    alias_method :logon, :login

    def logout
      if account_profile_link_present?
        account_profile_link.click
        if logout_link_present?
          logout_link.click
          if logged_out?
            @logged_in = false
          end
        end
      end
    end
    alias_method :logoff, :logout

    def session_token
      driver.execute_script('return localStorage.getItem("sessionKey");')&.tr('"', '')
    end

    # predicate methods

    def still_logged_in?
      @logged_in = account_profile_link_present?
    end

    private

    def username_field_xpath
      '//input[@type="email"]'
    end

    def username_field
      driver.find_element(:xpath, username_field_xpath)
    end

    def password_field_xpath
      '//input[@type="password"]'
    end

    def password_field
      driver.find_element(:xpath, password_field_xpath)
    end

    def login_page_submit_button_xpath
      '//button[@type="submit"]'
    end

    def login_page_submit_button
      driver.find_element(xpath: login_page_submit_button_xpath)
    end

    def account_profile_link_xpath
      '//app-icon[@icon="Navigation/Accounts more"]'
    end

    def account_profile_link
      driver.find_element(xpath: account_profile_link_xpath)
    end

    def logout_link_xpath
      '//a[@class="logout"]'
    end

    def logout_link
      driver.find_element(xpath: logout_link_xpath)
    end

    def enter_otp(otp)
      driver.find_elements(xpath: '//input[@autocomplete="one-time-code"]').each_with_index do |input, i|
        input.send_keys(otp[i])
      end
    end

    def driver
      @driver ||= (
        options = Selenium::WebDriver::Chrome::Options.new
        options.add_argument('--disable-blink-features=AutomationControlled')
        options.add_argument('--headless') if headless?
        driver = ::Selenium::WebDriver.for(:chrome, options: options)
        driver.manage.timeouts.implicit_wait = 5
        driver
      )
    end

    # private predicate methods

    def account_profile_link_present?
      driver.element_present?(:xpath, account_profile_link_xpath)
    end

    def headless?
      @headless
    end

    def logout_link_present?
      driver.element_present?(:xpath, logout_link_xpath)
    end
  end
end

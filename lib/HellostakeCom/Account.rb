# HellostakeCom/Account.rb
# HellostakeCom::Account

require 'selenium-webdriver'
require 'webaccount'

module HellostakeCom
  class Account < WebAccount
    class LoginFailed < StandardError; end

    PAGE_SELECTORS = {
      login_page_url: 'https://trading.hellostake.com/auth/login',
      login_page_username_field_selector: {xpath: '//input[@type="email"]'},
      login_page_password_field_selector: {xpath: '//input[@type="password"]'},
      login_page_submit_button_selector: {xpath: '//button[@type="submit"]'},
      otp_inputs_selector: {xpath: '//input[@autocomplete="one-time-code"]'},
      account_profile_link_selector: {xpath: '//app-icon[@icon="Navigation/Accounts more"]'},
      logout_button_selector: {xpath: '//stake-logout-button//button'},
      logged_out_selector: {xpath: '//input[@type="email"]'},
    }

    def initialize(username: nil, password: nil, otp: nil, headless: true)
      super(username: username, password: password, headless: headless)
      @otp = otp
    end

    def login(username: nil, password: nil, otp: nil)
      @logged_in = false
      username ||= self.username
      password ||= self.password
      otp ||= @otp
      validate_args(login_page_url: login_page_url, username: username, password: password, otp: otp)
      validate_otp(otp)
      driver.attempt do
        get_login_page
        enter_username(username)
        enter_password(password)
        sleep 0.5
        login_page_submit_button.click
        enter_otp(otp.to_s)
      end
      @logged_in = wait_for_accounts_icon
    end
    alias_method :logon, :login

    # The logout button is in the accounts menu, so as the menu is opened first. The button is waited for until it's shown, since a click while the menu is opening goes to the profile page instead.
    def logout
      click(account_profile_link_selector)
      wait_for(logout_button_selector)
      super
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

    # page selectors

    def otp_inputs_selector
      page_selectors[:otp_inputs_selector]
    end

    def account_profile_link_selector
      page_selectors[:account_profile_link_selector]
    end

    # logging in

    def validate_otp(otp)
      return if otp.to_s.match?(/\A\d{6}\z/)
      raise ArgumentError, "otp is not six digits."
    end

    # The inputs appear once the password is submitted, so as they're waited for.
    def enter_otp(otp)
      wait_for_otp_inputs
      driver.find_elements(*otp_inputs_selector.first).each_with_index{|input, i| input.send_keys(otp[i])}
    end

    # LoginFailed, unlike Selenium's TimeoutError, isn't retried by driver.attempt, so as a refused login isn't submitted again.
    def wait_for_otp_inputs
      wait_for(otp_inputs_selector)
    rescue Selenium::WebDriver::Error::TimeoutError
      raise LoginFailed, "Stake didn't ask for the one-time code: it refused the login."
    end

    def wait_for_accounts_icon
      driver_wait.until{account_profile_link_present?}
    rescue Selenium::WebDriver::Error::TimeoutError
      raise LoginFailed, "Stake didn't log in once the one-time code was entered: it may be wrong or have expired."
    end

    # private predicate methods

    def account_profile_link_present?
      driver.element_present?(*account_profile_link_selector.first)
    end
  end
end

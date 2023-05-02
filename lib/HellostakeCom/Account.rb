# HellostakeCom/Account.rb
# HellostakeCom::Account

# 20230502
# 0.2.0

# Capabilties:
# 1. Go to the login page.
# 2. Enter usename and password.
# 3. Submit the form.
# 0.1:
# 4. Retrive the OTP.
# 5. Enter/submit OTP.
# 0.2:
# 6. Able to retrieve the session token.

require 'WebAccount'

module HellostakeCom
  class Account < WebAccount
    PAGE_IDS = {
      login_page_url: 'https://trading.hellostake.com/sign-in',
      login_page_username_field_id: nil,
      login_page_password_field_id: nil,
      login_page_submit_button_id: nil,
      logout_button_id: nil,
      logged_out_xpath: '//a[@name="signinForm"]'
    }

    def initialize(username: nil, password: nil, otp: nil)
      super(
        username: username, password: password,
        login_page_url: PAGE_IDS[:login_page_url],
        login_page_username_field_id: PAGE_IDS[:login_page_username_field_id],
        login_page_password_field_id: PAGE_IDS[:login_page_password_field_id],
        login_page_submit_button_id: PAGE_IDS[:login_page_submit_button_id],
        logout_button_id: PAGE_IDS[:logout_button_id],
        logged_out_xpath: PAGE_IDS[:logged_out_xpath],
      )
      @otp = otp
    end

    def login(username: nil, password: nil, otp: nil)
      @logged_in = false
      username ||= self.username
      password ||= self.password
      attempts = 0
      driver.attempt do
        get_login_page
        enter_username(username)
        enter_password(password)
        login_page_submit_button.click
        enter_otp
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
      driver.execute_script('return localStorage.getItem("sessionKey");')
    end

    # predicate methods

    def logged_out?
      driver.element_present?(:xpath, @logged_out_xpath)
    end

    private

    def username_field_xpath
      '//input[@name="username"]'
    end

    def username_field
      driver.find_element(:xpath, username_field_xpath)
    end

    def password_field_xpath
      '//input[@name="password"]'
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
      '//a[@href="/account/profile"]'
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

    def otp
      `otp-cli clip stake`
      `pbpaste`
    end

    def enter_otp
      (2..7).each do |n|
        driver.find_element(id: "input_#{n}").send_keys(otp[n - 2])
      end
    end

    def driver
      @driver ||= (
        options = Selenium::WebDriver::Chrome::Options.new
        options.add_argument('--disable-blink-features=AutomationControlled')
        driver = ::Selenium::WebDriver.for(:chrome, capabilities: [options])
        driver.manage.timeouts.implicit_wait = 5
        driver
      )
    end

    # private predicate methods

    def account_profile_link_present?
      driver.element_present?(:xpath, account_profile_link_xpath)
    end

    def logout_link_present?
      driver.element_present?(:xpath, logout_link_xpath)
    end
  end
end

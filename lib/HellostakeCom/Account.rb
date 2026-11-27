# HellostakeCom/Account.rb
# HellostakeCom::Account

# 20261127
# 0.3.3

# Changes:
# -/0: Use Ruby TOTP library instead of shelling out, allow for headless operation, and fix for changes on the site.
# 1. + require 'rotp'
# 2. - otp()
# 3. ~ enter_otp()
# 4. ~ username_field_xpath()
# 5. ~ password_field_xpath()
# 6. ~ account_profile_link_xpath()
# 7. ~ session_token()
# 8. ~ initialize(): + headless:
# 9. + headless?()
# 10. ~ driver(): Fix call to ::Selenium::WebDriver.for; add --headless argument
# 0/1: Works with WebAccount 0.10.
# 1. - require 'rotp': It was unused, and isn't in the Gemfile.
# 2. /require 'WebAccount'/require 'webaccount'/: WebAccount's load file is webaccount.rb.
# 3. ~ initialize(): /logged_out_xpath:/logged_out_selector:/
# 4. ~ logged_out?(): Uses logged_out_selector.
# 5. ~ Gemfile: webaccount '~> 0.10'
# 1/2: login() enters the one-time code it's given, rather than only one given to new().
# 1. ~ login(): Passes its otp:, or new()'s, to enter_otp().
# 2. ~ login(): - attempts, which was unused.
# 3. ~ enter_otp(): + otp argument.
# 4. - Brewfile: It was for the one-time code command, which 0.3.0 stopped calling.
# 2/3: still_logged_in?() and logout() recognise Stake's logged-in and logged-out pages.
# 1. + require 'selenium-webdriver': Account uses Selenium itself.
# 2. ~ Gemfile: + selenium-webdriver '>= 4.0'
# 3. ~ PAGE_IDS: logged_out_xpath is the login page's email field, the anchor it named having gone from the site.
# 4. - logged_out?(): WebAccount's, which waits for the page, is used.
# 5. + still_logged_in?(): Checks for the accounts icon, WebAccount's checking for a logout button Stake doesn't have.
# 6. ~ session_token(): Returns nil where there's no token, rather than raising NoMethodError.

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

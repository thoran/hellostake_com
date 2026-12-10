# test/HellostakeCom/Account_test.rb

# Notes:
# 1. No browser and no Stake: only what doesn't depend on the site is tested. Every account which might reach for its browser is given a stand-in, so as none is started.

require_relative '../../lib/hellostake_com'

require 'minitest/autorun'
require 'minitest-spec-context'

describe HellostakeCom::Account do
  def accounts_icon
    '//app-icon[@icon="Navigation/Accounts more"]'
  end

  def email_field
    '//input[@type="email"]'
  end

  def stand_in_input
    input = Object.new
    input.define_singleton_method(:displayed?){true}
    input.define_singleton_method(:send_keys){|keys| (@keys ||= []) << keys}
    input.define_singleton_method(:keys){@keys || []}
    input
  end

  # Shows the elements given in present, finds the inputs given, and has the token given in its local storage.
  def stand_in_driver(present: [], inputs: [], token: nil)
    driver = Object.new
    driver.define_singleton_method(:attempt){|&block| block.call(self)}
    driver.define_singleton_method(:element_present?){|_how, what| present.include?(what)}
    driver.define_singleton_method(:find_elements){|*| inputs}
    driver.define_singleton_method(:execute_script){|*| token}
    driver
  end

  # As stand_in_driver, but retrying as WebAccount's driver does.
  def retrying_driver(**args)
    driver = stand_in_driver(**args)
    driver.singleton_class.send(:remove_method, :attempt)
    driver.extend(Thoran::Selenium::WebDriver::Driver::Attempt)
    driver
  end

  # Calls its block once, rather than waiting, and times out where it's false.
  def stand_in_wait
    wait = Object.new
    wait.define_singleton_method(:until){|&block| block.call || raise(Selenium::WebDriver::Error::TimeoutError)}
    wait
  end

  def account_with_driver(driver, **args)
    account = HellostakeCom::Account.new(**args)
    account.instance_variable_set(:@driver, driver)
    account
  end

  # Records each step of the login rather than taking it.
  def account_recording_login(driver: stand_in_driver(present: [accounts_icon]), **args)
    account = account_with_driver(driver, **args)
    steps = []
    submit_button = Object.new
    submit_button.define_singleton_method(:click){steps << :submit}
    wait = stand_in_wait
    account.define_singleton_method(:get_login_page){steps << :get_login_page}
    account.define_singleton_method(:enter_username){|username| steps << [:enter_username, username]}
    account.define_singleton_method(:enter_password){|password| steps << [:enter_password, password]}
    account.define_singleton_method(:sleep){|seconds| steps << [:sleep, seconds]}
    account.define_singleton_method(:login_page_submit_button){submit_button}
    account.define_singleton_method(:enter_otp){|otp| steps << [:enter_otp, otp]}
    account.define_singleton_method(:driver_wait){wait}
    [account, steps]
  end

  describe "#username and #password" do
    it "are those given" do
      account = HellostakeCom::Account.new(username: 'investor@example.com', password: 'secret')
      _(account.username).must_equal('investor@example.com')
      _(account.password).must_equal('secret')
    end

    it "can be set after construction" do
      account = HellostakeCom::Account.new
      account.username, account.password = 'investor@example.com', 'secret'
      _(account.username).must_equal('investor@example.com')
      _(account.password).must_equal('secret')
    end
  end

  describe "PAGE_SELECTORS" do
    it "logs in at Stake's login page" do
      _(HellostakeCom::Account.new.login_page_url).must_equal('https://trading.hellostake.com/auth/login')
    end

    it "finds the username by the login page's email field" do
      _(HellostakeCom::Account.new.login_page_username_field_selector).must_equal({xpath: email_field})
    end

    it "recognises a logged-out page by the login page's email field" do
      _(HellostakeCom::Account.new.logged_out_selector).must_equal({xpath: email_field})
    end

    it "logs out by the accounts menu's Log out button" do
      _(HellostakeCom::Account.new.logout_button_selector).must_equal({xpath: '//stake-logout-button//button'})
    end
  end

  describe "#initialize" do
    it "runs the browser headless unless told otherwise" do
      _(HellostakeCom::Account.new.send(:driver_options).args).must_include('--headless=new')
      _(HellostakeCom::Account.new(headless: false).send(:driver_options).args).wont_include('--headless=new')
    end
  end

  describe "#login" do
    it "names the one missing, before starting the browser" do
      account = HellostakeCom::Account.new(username: 'investor@example.com', password: 'secret')
      _(_{account.login}.must_raise(ArgumentError).message).must_equal('otp is missing.')
      _(account.instance_variable_get(:@driver)).must_be_nil
    end

    it "names every one missing" do
      _(_{HellostakeCom::Account.new.login}.must_raise(ArgumentError).message).must_equal('username, password, otp are missing.')
    end

    it "enters the username and password, pauses, submits, and then enters the one-time code" do
      account, steps = account_recording_login(username: 'investor@example.com', password: 'secret')
      account.login(otp: '123456')
      _(steps).must_equal([:get_login_page, [:enter_username, 'investor@example.com'], [:enter_password, 'secret'], [:sleep, 0.5], :submit, [:enter_otp, '123456']])
    end

    it "uses the one-time code given to login over one given to new" do
      account, steps = account_recording_login(username: 'investor@example.com', password: 'secret', otp: '111111')
      account.login(otp: '222222')
      _(steps.last).must_equal([:enter_otp, '222222'])
    end

    it "uses the one-time code given to new where login is given none" do
      account, steps = account_recording_login(username: 'investor@example.com', password: 'secret', otp: '111111')
      account.login
      _(steps.last).must_equal([:enter_otp, '111111'])
    end

    it "uses the username and password given to login over those given to new" do
      account, steps = account_recording_login(username: 'investor@example.com', password: 'secret')
      account.login(username: 'trader@example.com', password: 'hidden', otp: '123456')
      _(steps[1, 2]).must_equal([[:enter_username, 'trader@example.com'], [:enter_password, 'hidden']])
    end

    it "is logged in once the accounts icon shows" do
      account, _steps = account_recording_login(username: 'investor@example.com', password: 'secret')
      account.login(otp: '123456')
      _(account.logged_in?).must_equal(true)
    end

    it "takes a one-time code given as an Integer as its digits" do
      account, steps = account_recording_login(username: 'investor@example.com', password: 'secret')
      account.login(otp: 123456)
      _(steps.last).must_equal([:enter_otp, '123456'])
    end

    it "says where the one-time code isn't six digits, before starting the browser" do
      account = HellostakeCom::Account.new(username: 'investor@example.com', password: 'secret')
      ['12345', '1234567', '12345a', 12345].each do |otp|
        _(_{account.login(otp: otp)}.must_raise(ArgumentError).message).must_equal('otp is not six digits.')
      end
      _(account.instance_variable_get(:@driver)).must_be_nil
    end

    it "raises LoginFailed, without submitting the password again, where the one-time code isn't asked for" do
      account, steps = account_recording_login(driver: retrying_driver, username: 'investor@example.com', password: 'secret')
      account.singleton_class.send(:remove_method, :enter_otp)
      _(_{account.login(otp: '123456')}.must_raise(HellostakeCom::Account::LoginFailed).message).must_match(/refused the login/)
      _(steps.count(:submit)).must_equal(1)
      _(account.logged_in?).must_equal(false)
    end

    it "raises LoginFailed where the accounts icon doesn't show once the one-time code is entered" do
      account, _steps = account_recording_login(driver: stand_in_driver, username: 'investor@example.com', password: 'secret')
      _(_{account.login(otp: '123456')}.must_raise(HellostakeCom::Account::LoginFailed).message).must_match(/one-time code was entered/)
      _(account.logged_in?).must_equal(false)
    end
  end

  describe "#enter_otp" do
    it "types one digit into each of the one-time code's inputs" do
      inputs = Array.new(6){stand_in_input}
      account = account_with_driver(stand_in_driver(inputs: inputs))
      account.send(:enter_otp, '123456')
      _(inputs.map(&:keys)).must_equal([['1'], ['2'], ['3'], ['4'], ['5'], ['6']])
    end
  end

  describe "#logout" do
    # Records what's clicked and waited for; the logout button is given, or else isn't found.
    def account_recording_logout(logout_button: nil)
      account = account_with_driver(stand_in_driver(present: [email_field]))
      account.instance_variable_set(:@logged_in, true)
      steps = []
      wait = stand_in_wait
      account.define_singleton_method(:click){|selector| steps << [:click, selector]}
      account.define_singleton_method(:wait_for){|selector| steps << [:wait_for, selector]}
      account.define_singleton_method(:driver_wait){wait}
      account.define_singleton_method(:logout_button){logout_button || raise(Selenium::WebDriver::Error::NoSuchElementError)}
      [account, steps]
    end

    it "opens the accounts menu, waits for the logout button to show, clicks it, and is then logged out" do
      logout_button = Object.new
      logout_button.define_singleton_method(:click){@clicked = true}
      logout_button.define_singleton_method(:clicked?){!!@clicked}
      account, steps = account_recording_logout(logout_button: logout_button)
      account.logout
      _(steps).must_equal([[:click, {xpath: accounts_icon}], [:wait_for, {xpath: '//stake-logout-button//button'}]])
      _(logout_button.clicked?).must_equal(true)
      _(account.logged_in?).must_equal(false)
    end

    it "raises where the logout button isn't found, rather than doing nothing" do
      account, _steps = account_recording_logout
      _{account.logout}.must_raise(Selenium::WebDriver::Error::NoSuchElementError)
      _(account.logged_in?).must_equal(true)
    end

    it "is aliased as logoff" do
      _(HellostakeCom::Account.instance_method(:logoff)).must_equal(HellostakeCom::Account.instance_method(:logout))
    end
  end

  describe "#still_logged_in?" do
    it "is true, and so is logged_in?, where the accounts icon shows" do
      account = account_with_driver(stand_in_driver(present: [accounts_icon]))
      _(account.still_logged_in?).must_equal(true)
      _(account.logged_in?).must_equal(true)
    end

    it "is false, and so is logged_in?, where it doesn't" do
      account = account_with_driver(stand_in_driver(present: [email_field]))
      account.instance_variable_set(:@logged_in, true)
      _(account.still_logged_in?).must_equal(false)
      _(account.logged_in?).must_equal(false)
    end
  end

  describe "#logged_out?" do
    it "is WebAccount's, which waits for the page" do
      _(HellostakeCom::Account.instance_method(:logged_out?).owner).must_equal(WebAccount)
    end

    it "is true on the login page" do
      account = account_with_driver(stand_in_driver(present: [email_field]))
      _(account.logged_out?).must_equal(true)
    end
  end

  describe "#session_token" do
    it "is the one in local storage, without its quotes" do
      account = account_with_driver(stand_in_driver(token: '"abc123"'))
      _(account.session_token).must_equal('abc123')
    end

    it "is nil where there's none" do
      account = account_with_driver(stand_in_driver)
      _(account.session_token).must_be_nil
    end
  end
end

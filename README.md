# hellostake_com

## Description

Retrieve Stake's API session token by logging into its web trading platform (trading.hellostake.com) with an email address, password and OTP, via Selenium WebDriver and WebAccount.

## Installation

Add this line to your application's Gemfile:
```ruby
gem 'hellostake_com'
```
And then execute:
```shell
$ bundle
```
Or install it yourself as:
```shell
$ gem install hellostake_com
```

## Usage

### Getting a session token
```ruby
  require 'hellostake_com'

  stake_account = HellostakeCom::Account.new(username: email_address, password: password)
  stake_account.login(otp: '123456')
  session_token = stake_account.session_token
  stake_account.shutdown # Logs out if still logged in, then quits the browser.
```
The session token is the one Stake's own web app keeps in the browser's local storage. Stake's API takes it in a `Stake-Session-Token` header.

### Credentials

The username is the email address the Stake account is registered with. It and the password are given to `new`, or set afterwards, or given to `login` for that login alone:
```ruby
  stake_account = HellostakeCom::Account.new(username: email_address, password: password)
  stake_account.username, stake_account.password = email_address, password
  stake_account.login(username: email_address, password: password, otp: '123456')
```

### The one-time code

Stake asks for a one-time code after the password, from the authenticator app the account was set up with. It's given to `login`, or to `new`:
```ruby
  stake_account.login(otp: '123456')
  HellostakeCom::Account.new(username: email_address, password: password, otp: '123456').login
```
Where both are given, `login`'s is used. A code given to `login` is used for that login alone. A one-time code is good for only half a minute or so, so it's best given to `login` as it's got.

The code is its six digits, as a String, or as an Integer where it doesn't begin with 0.

Where the username, password or one-time code is missing, `login` raises an `ArgumentError` naming each one, before starting the browser. So it does where the one-time code isn't six digits.

### A failed login

Where Stake doesn't ask for the one-time code, or doesn't log in once it's entered, `login` raises `HellostakeCom::Account::LoginFailed`, its message saying which. The password isn't submitted again.
```ruby
  begin
    stake_account.login(otp: '123456')
  rescue HellostakeCom::Account::LoginFailed => e
    warn e.message
  end
```

### The browser

The browser is Chrome, started with its automation flags masked. It runs headless unless `headless: false` is given:
```ruby
  HellostakeCom::Account.new(username: email_address, password: password, headless: false)
```

## Contributing

1. Fork it: https://github.com/thoran/hellostake_com/fork
2. Create your feature branch: `git checkout -b my-new-feature`
3. Commit your changes: `git commit -am 'Add some feature'`
4. Push to the branch: `git push origin my-new-feature`
5. Create a new pull request

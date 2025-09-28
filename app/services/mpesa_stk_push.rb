require 'httparty'
require 'base64'

class MpesaStkPush
  include HTTParty
  base_uri "https://sandbox.safaricom.co.ke"

  def initialize
    @mpesa_consumer_key = ENV['MPESA_CONSUMER_KEY']
    @mpesa_consumer_secret = ENV['MPESA_CONSUMER_SECRET']
    @mpesa_short_code = ENV['MPESA_SHORT_CODE']
    @mpesa_callback_url = ENV['MPESA_CALLBACK_URL']
    @mpesa_passkey = ENV['MPESA_PASSKEY']
  end

  def access_token
    auth = {
      username: @mpesa_consumer_key,
      password: @mpesa_consumer_secret
    }

    response = self.class.get("/oauth/v1/generate?grant_type=client_credentials", basic_auth: auth);
    JSON.parse(response.body)['access_token']
  end

  def stk_push(amount, phone, account_reference, description)

    token = access_token
    timestamp = Time.now.strftime('%Y%m%d%H%M%S')
    password = Base64.strict_encode64("#{@mpesa_short_code}#{@mpesa_passkey}#{timestamp}")

    headers = {
      'Authorization': "Bearer #{token}",
      'Content-Type': 'application/json'
    }

    body = {
      "BusinessShortCode": @mpesa_short_code,
      "Password": password,
      "Timestamp": timestamp,
      "TransactionType": "CustomerPayBillOnline",
      "Amount": amount,
      "PartyA": phone,
      "PartyB": @mpesa_short_code,
      "PhoneNumber": phone,
      "CallBackURL": @mpesa_callback_url,
      "AccountReference": account_reference,
      "TransactionDesc": description
    }
    response = self.class.post("/mpesa/stkpush/v1/processrequest", headers: headers, body: body.to_json)
    JSON.parse(response.body)
  end
end
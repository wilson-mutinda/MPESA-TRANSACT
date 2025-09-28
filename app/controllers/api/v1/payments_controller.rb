class Api::V1::PaymentsController < ApplicationController

  # create_payment
  def create_payment
    begin
      # payment_params

      # item_param
      item_param = payment_params[:item].to_s.gsub(/\s+/, '').downcase
      if item_param.blank?
        render json: { errors: { item: "Item cannot be blank!"}}, status: :unprocessable_entity
        return
      else
        item_param = item_param.to_s.gsub(/\s+/, '').capitalize
      end

      # phone_param
      phone_param = payment_params[:phone].to_s.gsub(/\s+/, '')
      if phone_param.blank?
        render json: { errors: { phone: "Phone cannot be blank!"}}, status: :unprocessable_entity
        return
      else

        if phone_param.match?(/\A07\d{8}\z/)
          phone_param = phone_param.sub(/\A07/, '2547')
        elsif phone_param.match?(/\A01\d{8}\z/)
          phone_param = phone_param.sub(/\A01/, '2541')
        end

        # phone_format
        phone_format = /\A(2541|2547)\d{8}\z/

        unless phone_param.match?(phone_format)
          render json: { errors: { phone: "Invalid phone format!"}}, status: :unprocessable_entity
          return
        end

        phone_param = phone_param.to_s.gsub(/\s+/, '')
      end

      # amount_param
      amount_param = payment_params[:amount]
      if amount_param.blank?
        render json: { errors: { amount: "Amount cannot be blank!"}}, status: :unprocessable_entity
        return
      else
        # amount cannot be below 0
        if amount_param <= 0
          render json: { errors: { amount: "Insufficient amount in your account!"}}, status: :unprocessable_entity
          return
        end
      end
      amount_param = amount_param

      # create_payment
      created_payment = Payment.create(
        item: item_param,
        phone: phone_param,
        amount: amount_param,
        status: 'Pending...'
      )
      if created_payment
        # send stk_push
        mpesa = MpesaStkPush.new
        stk_response = mpesa.stk_push(
          amount_param,
          phone_param,
          created_payment.id.to_s,
          "Sending STK Push..."
        )
        if stk_response
          checkout_request_id = stk_response['CheckoutRequestID']
          created_payment = created_payment.update(
            status: "Processing...",
            checkout_request_id: checkout_request_id
          )
        end
        render json: { message: "Mpesa sending stk push...", response: stk_response}, status: :ok
      else
        render json: { error: "Error creating payment:", info: created_payment.errors.full_messages }, status: :unprocessable_entity
        return
      end
    rescue => e
      render json: { error: "Something went wrong!", message: e.message }, status: :internal_server_error
    end
    
  end

  # mpesa_callback
  def mpesa_callback
    begin
      callback_body = JSON.parse(request.body.read)
      stk_callback = callback_body['Body']['stkCallback']

      checkout_request_id = stk_callback['CheckoutRequestID']
      result_code = stk_callback['ResultCode']
      callback_metadata = stk_callback['CallbackMetadata']['Item']

      if result_code == 0
        metadata = {}
        callback_metadata.each do |item|
          metadata[item['Name']] = item['Value']
        end

        mpesa_receipt = metadata['MpesaReceiptNumber']
        raw_date = metadata['TransactionDate'].to_s
        transaction_date = DateTime.strptime(raw_date, '%Y%m%d%H%M%S')

        payment = Payment.find_by(checkout_request_id: checkout_request_id)
        if payment
          payment = payment.update(
            status: 'Completed',
            mpesa_receipt_number: mpesa_receipt,
            transaction_date: transaction_date
          )
          render json: { message: "Payment successful!"}, status: :ok
        else
          render json: { error: "Payment Error:", info: payment.errors.full_messages }, status: :internal_server_error
        end

      end
    rescue => e
      render json: { error: "Something went wrong!", message: e.message }, status: :internal_server_error
    end
    
  end

  # privately hold payment_params
  private
  def payment_params
    params.require(:payment).permit(:item, :phone, :amount, :status)
  end
end

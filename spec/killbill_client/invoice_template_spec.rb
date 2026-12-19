require 'spec_helper'

describe KillBillClient::Model::Invoice do

  let(:options) { {:api_key => 'key', :api_secret => 'secret'} }
  let(:template) { '<html>{{text.invoiceTitle}}</html>' }

  def response(klass, code, message, body = '')
    response = klass.new('1.1', code.to_s, message)
    response['Content-Type'] = 'text/html'
    response.instance_variable_set(:@read, true)
    response.instance_variable_set(:@body, body)
    response
  end

  def expect_get(path)
    expect(KillBillClient::API).to receive(:get).with(path, {}, hash_including(options)).ordered
  end

  describe '.get_invoice_template' do
    it 'reads the manual pay template at manualPayTemplate' do
      expect_get('/1.0/kb/invoices/manualPayTemplate').and_return(response(Net::HTTPOK, 200, 'OK', template))

      expect(KillBillClient::Model::Invoice.get_invoice_template(true, nil, options)).to eq(template)
    end

    it 'does not put the locale in the manual pay template path' do
      expect_get('/1.0/kb/invoices/manualPayTemplate').and_return(response(Net::HTTPOK, 200, 'OK', template))

      expect(KillBillClient::Model::Invoice.get_invoice_template(true, 'fr_FR', options)).to eq(template)
    end

    it 'reads the automatic pay template at template' do
      expect_get('/1.0/kb/invoices/template').and_return(response(Net::HTTPOK, 200, 'OK', template))

      expect(KillBillClient::Model::Invoice.get_invoice_template(false, nil, options)).to eq(template)
    end
  end

  describe '.upload_invoice_template' do
    it 'uploads the manual pay template and reads it back at manualPayTemplate' do
      expect(KillBillClient::API).to receive(:post)
                                       .with('/1.0/kb/invoices/manualPayTemplate', template, {:deleteIfExists => true}, hash_including(options))
                                       .and_return(response(Net::HTTPCreated, 201, 'Created'))
                                       .ordered
      expect_get('/1.0/kb/invoices/manualPayTemplate').and_return(response(Net::HTTPOK, 200, 'OK', template))

      expect(KillBillClient::Model::Invoice.upload_invoice_template(template, true, true, 'user', nil, nil, options)).to eq(template)
    end
  end
end

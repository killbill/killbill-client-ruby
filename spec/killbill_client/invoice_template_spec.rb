require 'spec_helper'

describe KillBillClient::Model::Invoice do

  let(:options) { {:api_key => 'key', :api_secret => 'secret'} }
  let(:template) { '<html>{{text.invoiceTitle}}</html>' }

  def html_response(body)
    response = Net::HTTPOK.new('1.1', '200', 'OK')
    response['Content-Type'] = 'text/html'
    response.instance_variable_set(:@read, true)
    response.instance_variable_set(:@body, body)
    response
  end

  def error(klass, code, message)
    response = klass.new('1.1', code.to_s, message)
    response.instance_variable_set(:@read, true)
    response.instance_variable_set(:@body, '')
    KillBillClient::API::ResponseError.error_for(code, Net::HTTP::Get.new('/'), response)
  end

  def expect_get(path)
    expect(KillBillClient::API).to receive(:get).with(path, {}, hash_including(options)).ordered
  end

  describe '.get_invoice_template' do
    it 'reads the manual pay template at manualPayTemplate (Kill Bill >= 0.25.8)' do
      expect_get('/1.0/kb/invoices/manualPayTemplate').and_return(html_response(template))

      expect(KillBillClient::Model::Invoice.get_invoice_template(true, nil, options)).to eq(template)
    end

    it 'falls back to manualPayTemplate/{locale} when Kill Bill answers 405 (Kill Bill < 0.25.8)' do
      expect_get('/1.0/kb/invoices/manualPayTemplate').and_raise(error(Net::HTTPMethodNotAllowed, 405, 'Method Not Allowed'))
      expect_get('/1.0/kb/invoices/manualPayTemplate/en').and_return(html_response(template))

      expect(KillBillClient::Model::Invoice.get_invoice_template(true, nil, options)).to eq(template)
    end

    it 'uses the given locale in the fallback path' do
      expect_get('/1.0/kb/invoices/manualPayTemplate').and_raise(error(Net::HTTPMethodNotAllowed, 405, 'Method Not Allowed'))
      expect_get('/1.0/kb/invoices/manualPayTemplate/fr_FR').and_return(html_response(template))

      expect(KillBillClient::Model::Invoice.get_invoice_template(true, 'fr_FR', options)).to eq(template)
    end

    it 'does not fall back when the manual pay template does not exist (404)' do
      expect_get('/1.0/kb/invoices/manualPayTemplate').and_raise(error(Net::HTTPNotFound, 404, 'Not Found'))

      expect { KillBillClient::Model::Invoice.get_invoice_template(true, nil, options) }.to raise_error(KillBillClient::API::NotFound)
    end

    it 'does not fall back for the automatic pay template' do
      expect_get('/1.0/kb/invoices/template').and_raise(error(Net::HTTPMethodNotAllowed, 405, 'Method Not Allowed'))

      expect { KillBillClient::Model::Invoice.get_invoice_template(false, nil, options) }.to raise_error(KillBillClient::API::ResponseError) { |e| expect(e.code).to eq(405) }
    end
  end

  describe '.upload_invoice_template' do
    it 'returns the uploaded manual pay template on Kill Bill < 0.25.8' do
      created = Net::HTTPCreated.new('1.1', '201', 'Created')
      created.instance_variable_set(:@read, true)
      created.instance_variable_set(:@body, '')
      expect(KillBillClient::API).to receive(:post)
                                       .with('/1.0/kb/invoices/manualPayTemplate', template, {:deleteIfExists => true}, hash_including(options))
                                       .and_return(created)
      expect_get('/1.0/kb/invoices/manualPayTemplate').and_raise(error(Net::HTTPMethodNotAllowed, 405, 'Method Not Allowed'))
      expect_get('/1.0/kb/invoices/manualPayTemplate/en').and_return(html_response(template))

      expect(KillBillClient::Model::Invoice.upload_invoice_template(template, true, true, 'user', nil, nil, options)).to eq(template)
    end
  end
end

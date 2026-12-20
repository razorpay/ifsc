# frozen_string_literal: true

require 'ifsc'
require 'bank'

describe Razorpay::IFSC::IFSC do
  let(:mocked_response) do
    JSON.parse(File.read 'tests/fixture/HDFC0CAGSBK.json')
  end
  let(:dummy_code) { 'foo' }
  let(:code_double) { double('code double') }
  let(:code) { described_class.new(mocked_response['IFSC']) }

  describe '.get' do
    before do
      allow(code).to receive(:api_data).and_return(mocked_response)
    end

    it 'should parse the IFSC details correctly from the server' do
      fetched_code = code.get

      expect(fetched_code.bank).to eq mocked_response['BANK']
      expect(fetched_code.ifsc).to eq mocked_response['IFSC']
      expect(fetched_code.branch).to eq mocked_response['BRANCH']
      expect(fetched_code.address).to eq mocked_response['ADDRESS']
      expect(fetched_code.contact).to eq mocked_response['CONTACT']
      expect(fetched_code.city).to eq mocked_response['CITY']
      expect(fetched_code.district).to eq mocked_response['DISTRICT']
      expect(fetched_code.state).to eq mocked_response['STATE']
      expect(fetched_code.centre).to eq mocked_response['CENTRE']
      expect(fetched_code.micr).to eq mocked_response['MICR']
      expect(fetched_code.upi).to eq mocked_response['UPI']
      expect(fetched_code.imps).to eq mocked_response['IMPS']
      expect(fetched_code.neft).to eq mocked_response['NEFT']
      expect(fetched_code.rtgs).to eq mocked_response['RTGS']
      expect(fetched_code.swift).to eq mocked_response['SWIFT']
    end

    it 'should set @valid to true and skip local validation' do
      fetched_code = code.get

      expect(fetched_code.instance_variable_get(:@valid)).to eq true
      expect(fetched_code.valid?).to eq true
    end
  end

  describe 'request host' do
    it 'should stay on the API host' do
      expect(HTTParty).to receive(:get) do |path, options|
        uri = HTTParty::Request.new(Net::HTTP::Get, path, options).uri
        expect(uri.to_s).to eq "#{described_class::API}#{mocked_response['IFSC']}"
        double(code: 200, body: '{}')
      end
      code.get
    end

    ['//example.com/', 'https://example.com/', '@example.com/', '?x=1', '../x', 'HDFC 0', "HDFC0CAGSBK\n//example.com", nil].each do |input|
      it "should not make a request for #{input.inspect}" do
        expect(HTTParty).not_to receive(:get)
        expect { described_class.new(input).get }.to raise_error(Razorpay::IFSC::InvalidCodeError)
      end
    end
  end

  describe 'non-JSON response' do
    it 'should raise ServerError without the response body' do
      allow(HTTParty).to receive(:get).and_return(double(code: 200, body: '<html>secret</html>'))
      expect { code.get }.to raise_error(Razorpay::IFSC::ServerError, 'IFSC API returned invalid JSON')
    end
  end

  describe '.get_bank_name' do
    before do
      allow(code).to receive(:api_data).and_return(mocked_response)
    end

    it 'should load the bank name into the object' do
      expect(code.bank).to be_nil
      code.get
      expect(code.bank).to eq mocked_response['BANK']
    end
  end

  describe '.class' do
    describe '.find' do
      it 'should validate and return the fetched object' do
        expect(described_class).to receive(:new).with(dummy_code).and_return(code_double)
        expect(code_double).to receive(:get)
        described_class.find(dummy_code)
      end
    end

    describe '#bank_name_for(code)' do
      it 'should return the correct bank name' do
        expect(described_class.bank_name_for(mocked_response['IFSC'])).to eq mocked_response['BANK']
      end

      it 'should return the correct sublet bank name' do
        expect(described_class.bank_name_for('ALLA0AU1002')).to eq 'Allahabad Up Gramin Bank'
      end

      it 'should return the correct sublet bank name for custom sublets' do
        expect(described_class.bank_name_for('KSCB0006001')).to eq 'Tumkur District Central Bank'
        expect(described_class.bank_name_for('WBSC0KPCB01')).to eq 'Kolkata Police Co-operative Bank'
        expect(described_class.bank_name_for('YESB0ADB002')).to eq 'Amravati District Central Co-operative Bank'
      end
    end

    describe '#valid?' do
      it 'should validate regular numeric branch codes' do
        expect(described_class.valid?('KKBK0000261')).to eq true
        expect(described_class.valid?('HDFC0002854')).to eq true
        expect(described_class.valid?('KARB0000001')).to eq true
        expect(described_class.valid?('DLXB0000097')).to eq true
      end

      it 'should validate string branch codes' do
        expect(described_class.valid?('BOTM0NEEMRA')).to eq true
        expect(described_class.valid?('BARB0ZOOTIN')).to eq true
      end

      it 'should not validate invalid codes' do
        expect(described_class.valid?('BOTM0XEEMRA')).to eq false
        expect(described_class.valid?('BOTX0000000')).to eq false
        expect(described_class.valid?('BOTX0000500')).to eq false
        expect(described_class.valid?('BOTM0000500')).to eq false
        expect(described_class.valid?('DLXB0000500')).to eq false
      end
    end

    describe '#validate!' do
      context 'when valid? returns false' do
        before do
          allow(described_class).to receive(:valid?).with(dummy_code).and_return(false)
        end
        it 'should raise an error when validations fail' do
          expect { described_class.validate!(dummy_code) }.to raise_error(Razorpay::IFSC::InvalidCodeError)
        end
      end
    end
  end
end

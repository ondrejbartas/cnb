require 'net/http'
require 'json'
require 'date'
require 'uri'

module CNB
  class Parser
    attr_reader :date

    LOCAL_CURRENCY = 'CZK'
    # www.cnb.cz refuses connections from Google Cloud addresses; the API host does not.
    CNB_API = "https://api.cnb.cz/cnbapi/exrates/daily"
    OPEN_TIMEOUT = 10
    READ_TIMEOUT = 20

    def initialize(date = Date.today)
      @request_date = date
      @date = nil
      @currencies = {}
    end

    def parse
      rates = JSON.parse(get_rates).fetch('rates')

      rates.each do |item|
        # A day without a fixing (weekend, holiday, before 14:30) answers with the last published one.
        @date ||= Date.iso8601(item['validFor'])
        @currencies[item['currencyCode']] = item['rate'].to_f / item['amount'].to_f
      end
    end

    def rate(currency)
      @currencies[currency]
    end

    private

    def get_rates
      url = URI(CNB_API)
      url.query = URI.encode_www_form(date: @request_date.strftime('%Y-%m-%d'), lang: 'EN')

      response = Net::HTTP.start(url.host, url.port, use_ssl: true,
                                 open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT) do |http|
        http.request(Net::HTTP::Get.new(url))
      end

      raise "Response was not 200, response was #{response.code}" if response.code != "200"
      response.body
    end
  end
end

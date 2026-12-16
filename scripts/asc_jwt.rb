require 'base64'
require 'json'
require 'openssl'

def base64url(bytes)
  Base64.urlsafe_encode64(bytes, padding: false)
end

key_path = File.join(ENV.fetch('RUNNER_TEMP'), 'asc-api-key.p8')
key = OpenSSL::PKey.read(File.binread(key_path))
abort 'App Store Connect requires a P-256 key.' unless key.is_a?(OpenSSL::PKey::EC) && key.group.curve_name == 'prime256v1'

now = Time.now.to_i
header = base64url(JSON.generate(alg: 'ES256', kid: ENV.fetch('ASC_KEY_ID'), typ: 'JWT'))
claims = base64url(JSON.generate(iss: ENV.fetch('ASC_ISSUER_ID'), aud: 'appstoreconnect-v1', iat: now, exp: now + 600))
message = "#{header}.#{claims}"
integers = OpenSSL::ASN1.decode(key.sign('SHA256', message)).value
# ES256 uses two fixed-width integers, rather than OpenSSL's DER signature.
signature = integers.map { |integer| integer.value.to_s(2).rjust(32, "\0".b) }.join
print "#{message}.#{base64url(signature)}"

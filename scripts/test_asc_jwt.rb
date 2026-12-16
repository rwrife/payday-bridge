require 'base64'
require 'json'
require 'openssl'
require 'open3'
require 'rbconfig'
require 'tmpdir'

Dir.mktmpdir do |dir|
  key = OpenSSL::PKey::EC.generate('prime256v1')
  File.binwrite(File.join(dir, 'asc-api-key.p8'), key.private_to_pem)
  env = { 'RUNNER_TEMP' => dir, 'ASC_KEY_ID' => 'TESTKEY', 'ASC_ISSUER_ID' => 'test-issuer' }
  token, status = Open3.capture2(env, RbConfig.ruby, File.join(__dir__, 'asc_jwt.rb'))
  abort 'JWT generation failed.' unless status.success?

  header, claims, signature = token.split('.')
  header_data = JSON.parse(Base64.urlsafe_decode64(header))
  claims_data = JSON.parse(Base64.urlsafe_decode64(claims))
  abort 'Unexpected App Store Connect JWT header.' unless header_data == { 'alg' => 'ES256', 'kid' => 'TESTKEY', 'typ' => 'JWT' }
  abort 'Unexpected App Store Connect JWT claims.' unless claims_data['iss'] == 'test-issuer' &&
    claims_data['aud'] == 'appstoreconnect-v1' && claims_data['exp'] - claims_data['iat'] == 600

  raw = Base64.urlsafe_decode64(signature)
  abort 'ES256 signature must be 64 bytes.' unless raw.bytesize == 64
  fields = [raw.byteslice(0, 32), raw.byteslice(32, 32)].map do |bytes|
    OpenSSL::ASN1::Integer.new(OpenSSL::BN.new(bytes, 2))
  end
  der = OpenSSL::ASN1::Sequence.new(fields).to_der
  abort 'ES256 signature did not verify.' unless key.verify('SHA256', der, "#{header}.#{claims}")
  puts 'App Store Connect JWT signature and claims verified.'
end

#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint sijia_base_kit.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'sijia_base_kit'
  s.version          = '0.0.1'
  s.summary          = 'Base Kit'
  s.description      = <<-DESC
Base Kit
                       DESC
  s.homepage         = 'http://example.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Your Company' => 'email@example.com' }
  s.source           = { :path => '.' }
  s.source_files = 'Classes/**/*'
  s.public_header_files = 'Classes/**/*.h'
  s.frameworks = 'AppKit', 'Network', 'MetricKit'
  s.dependency 'FlutterMacOS'
  s.platform = :osx, '12.0'

  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '6.0'
end

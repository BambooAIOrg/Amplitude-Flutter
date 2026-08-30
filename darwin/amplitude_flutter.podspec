#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint amplitude_flutter.podspec` to validate before publishing.
#
raise 'Bamboo self-hosted amplitude_flutter requires Flutter Swift Package Manager; CocoaPods would resolve unpatched upstream binaries and is intentionally unsupported.'

Pod::Spec.new do |s|
  s.name             = 'amplitude_flutter'
  s.version          = '4.7.1-bamboo.1'
  s.summary          = 'Bamboo self-hosted analytics transport for Flutter.'
  s.description      = <<-DESC
Bamboo's self-hosted Amplitude transport for Flutter applications.
                       DESC
  s.homepage         = 'https://github.com/BambooAIOrg/Amplitude-Flutter'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'BambooAIOrg' => 'https://github.com/BambooAIOrg' }

  s.source           = { :path => '.' }
  s.source_files = 'amplitude_flutter/Sources/amplitude_flutter/**/*.swift'

  # If your plugin requires a privacy manifest, for example if it collects user
  # data, update the PrivacyInfo.xcprivacy file to describe your plugin's
  # privacy impact, and then uncomment this line. For more information,
  # see https://developer.apple.com/documentation/bundleresources/privacy_manifest_files
  # s.resource_bundles = {'amplitude_flutter_privacy' => ['Resources/PrivacyInfo.xcprivacy']}

  s.ios.dependency 'Flutter'
  s.osx.dependency 'FlutterMacOS'
  s.ios.deployment_target = '13.0'
  s.osx.deployment_target = '10.15'

    s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'DEBUG_INFORMATION_FORMAT' => 'dwarf-with-dsym'
  }
  s.swift_version = '5.9'
end

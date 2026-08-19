project 'PoseFinder.xcodeproj'

# Uncomment the next line to define a global platform for your project
platform :ios, '15.0'

target 'PoseFinder' do
  # Comment the next line if you don't want to use dynamic frameworks
  use_frameworks!

  # Pods for PoseFinder

  pod 'GoogleMLKit/PoseDetection', '3.2.0'

  target 'PoseFinderTests' do
    inherit! :search_paths
  end

end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    if target.respond_to?(:product_type) && target.product_type == "com.apple.product-type.bundle"
      target.build_configurations.each do |config|
        config.build_settings['CODE_SIGNING_ALLOWED'] = 'NO'
        config.build_settings['CODE_SIGNING_REQUIRED'] = 'NO'
      end
    end
  end
end
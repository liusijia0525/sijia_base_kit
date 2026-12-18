require 'yaml'
require 'xcodeproj'

class AppleBuildUtils
  def initialize(platform_dir)
    @platform_dir = File.expand_path(platform_dir)
  end

  def func_get_flutter_version
    path = File.expand_path('../pubspec.yaml', @platform_dir)
    data = YAML.safe_load(File.read(path))
    version = data['version'] if data.is_a?(Hash)
    parts = /\A([^+\s]+)\+([0-9]+)\z/.match(version.strip) if version.is_a?(String)
    unless parts && parts[2].to_i.between?(1, 2_147_483_647)
      raise "Expected version: name+positiveBuildNumber in #{path}, got #{version.inspect}"
    end
    [parts[0], parts[1], parts[2]]
  end

  def func_update_version(update_build_config = true, update_info_plist = false)
    version, name, number = func_get_flutter_version
    if update_build_config
      update_runner('MARKETING_VERSION' => name, 'CURRENT_PROJECT_VERSION' => number,
                    'flutter_version' => version)
    end
    if update_info_plist
      path = File.join(@platform_dir, 'Runner', 'Info.plist')
      plist = Xcodeproj::Plist.read_from_path(path)
      plist['CFBundleShortVersionString'] = name
      plist['CFBundleVersion'] = number
      Xcodeproj::Plist.write_to_path(plist, path)
    end
    puts "Runner flutter_version: #{version}"
  end

  def func_print_build_settings
    runner.build_configurations.each do |config|
      puts "Runner #{config.name}"
      config.build_settings.each { |key, value| puts "  #{key} = #{value}" }
    end
  end

  def func_set_bundle_identifier(bundle_id)
    raise 'Missing bundle identifier' if bundle_id.to_s.strip.empty?

    update_runner('PRODUCT_BUNDLE_IDENTIFIER' => bundle_id)
  end

  def func_set_signing(team_id = nil, profile = nil)
    settings = {}
    settings['DEVELOPMENT_TEAM'] = team_id unless team_id.to_s.empty?
    settings['PROVISIONING_PROFILE_SPECIFIER'] = profile unless profile.to_s.empty?
    update_runner(settings)
  end

  def run(action = nil, *args)
    case action
    when 'func_get_flutter_version' then puts func_get_flutter_version.first
    when 'func_print_build_settings' then func_print_build_settings
    when 'func_update_version' then func_update_version(args.fetch(0, 'true') == 'true', args[1] == 'true')
    when 'func_set_bundle_identifier' then func_set_bundle_identifier(*args)
    when 'func_set_signing' then func_set_signing(*args)
    else abort "Unknown build_utils.rb action: #{action}"
    end
  end

  private

  def runner
    project = Xcodeproj::Project.open(File.join(@platform_dir, 'Runner.xcodeproj'))
    project.targets.find { |target| target.name == 'Runner' } || raise('Missing Runner target')
  end

  def update_runner(settings)
    target = runner
    changed = false
    target.build_configurations.each do |config|
      settings.each do |key, value|
        next if config.build_settings[key] == value

        config.build_settings[key] = value
        changed = true
      end
    end
    target.project.save if changed
  end
end

# Adiciona ao ios/Runner.xcodeproj a extensão BrewTimer (a Live Activity da
# #205): o alvo, os arquivos, o App Group e a cópia para dentro do app.
# Roda uma vez, na máquina (gem install xcodeproj); o resultado vai no git.
require 'xcodeproj'

project = Xcodeproj::Project.open(File.join(__dir__, '..', 'ios', 'Runner.xcodeproj'))
runner = project.targets.find { |t| t.name == 'Runner' }
abort 'BrewTimer já existe' if project.targets.any? { |t| t.name == 'BrewTimer' }

ext = project.new_target(:app_extension, 'BrewTimer', :ios, '16.1', nil, :swift)

group = project.main_group.new_group('BrewTimer', 'BrewTimer')
swift = group.new_file('BrewTimerLiveActivity.swift')
group.new_file('Info.plist')
group.new_file('BrewTimer.entitlements')
ext.add_file_references([swift])

# O tipo da atividade entra nos dois alvos.
runner_group = project.main_group.children.find { |g| g.display_name == 'Runner' }
attrs = runner_group.new_file('BrewTimerAttributes.swift')
runner_group.new_file('Runner.entitlements')
runner.add_file_references([attrs])
ext.add_file_references([attrs])

%w[WidgetKit SwiftUI].each do |name|
  ref = project.frameworks_group.new_file("System/Library/Frameworks/#{name}.framework", :sdk_root)
  ext.frameworks_build_phase.add_file_reference(ref, true)
end

# A versão vem do Flutter, como no app: as mesmas xcconfig.
runner.build_configurations.each do |runner_config|
  config = ext.build_configurations.find { |c| c.name == runner_config.name }
  if config.nil?
    config = project.new(Xcodeproj::Project::Object::XCBuildConfiguration)
    config.name = runner_config.name
    config.build_settings = ext.build_configurations.first.build_settings.dup
    ext.build_configuration_list.build_configurations << config
  end
  config.base_configuration_reference = runner_config.base_configuration_reference
  s = config.build_settings
  s['PRODUCT_BUNDLE_IDENTIFIER'] = 'dev.nunesvictor.brewdex.BrewTimer'
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['INFOPLIST_FILE'] = 'BrewTimer/Info.plist'
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['CODE_SIGN_ENTITLEMENTS'] = 'BrewTimer/BrewTimer.entitlements'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = '16.1'
  s['SWIFT_VERSION'] = '5.0'
  s['TARGETED_DEVICE_FAMILY'] = '1,2'
  s['SKIP_INSTALL'] = 'YES'
  s['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks']
  runner_config.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
end

# O app depende da extensão e a copia para PlugIns/.
runner.add_dependency(ext)
embed = runner.new_copy_files_build_phase('Embed Foundation Extensions')
embed.symbol_dst_subfolder_spec = :plug_ins
build_file = embed.add_file_reference(ext.product_reference, true)
build_file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
# Antes do "Thin Binary" do Flutter.
runner.build_phases.delete(embed)
index = runner.build_phases.index { |p| p.respond_to?(:name) && p.name.to_s.include?('Thin Binary') } || runner.build_phases.size
runner.build_phases.insert(index, embed)

project.save
puts "BrewTimer adicionado (#{ext.build_configurations.map(&:name).join(', ')})"

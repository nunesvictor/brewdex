# Põe os sons das notificações (#204) nos recursos do app do iPhone: o iOS
# só toca um som de notificação que esteja no bundle. Gerados de
# assets/sounds/colher.mp3 (ver assets/sounds/ORIGEM.md). Roda uma vez, na
# máquina (gem install xcodeproj); o resultado vai no git.
require 'xcodeproj'

project = Xcodeproj::Project.open(File.join(__dir__, '..', 'ios', 'Runner.xcodeproj'))
runner = project.targets.find { |t| t.name == 'Runner' }
group = project.main_group.children.find { |g| g.display_name == 'Runner' }
sounds = group.children.find { |g| g.display_name == 'Sounds' } || group.new_group('Sounds', 'Sounds')
%w[colher.caf colher-2x.caf].each do |name|
  next if sounds.files.any? { |f| f.display_name == name }
  runner.resources_build_phase.add_file_reference(sounds.new_file(name), true)
end
project.save
puts 'Sons nos recursos do Runner'

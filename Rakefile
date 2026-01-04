require 'rake/clean'
require 'json'
require 'erb'
require './helpers'

task :default => [:dtsi, :keymap, :dot, :pdf]

#-----------------------------------------------------------------------------
# ZMK configuration snippet (DTSI)
#-----------------------------------------------------------------------------

keymap_zmk = File.readlines('keymap.zmk')
POS_BY_KEY = keymap_zmk.grep(/^#define POS_[LR]H_\w+ \d+/).map do |line|
  (_define, name, value) = line.split
  key = name[/_(.+)/, 1]
  pos = Integer(value)
  [key, pos]
end.to_h
KEY_BY_POS = POS_BY_KEY.invert

keymap_json = JSON.load_file('keymap.json')
layers = keymap_json["layer_names"].zip(keymap_json["layers"]).to_h
layer_names = keymap_json["layer_names"]
ALPHA_LAYERS_COUNT = layer_names.find_index("Typing")
NORMAL_LAYERS_COUNT = keymap_json["layer_names"].find_index("Lower")
alpha_layer_ids = (0...ALPHA_LAYERS_COUNT).to_a.join(" ")
typing_layer_ids = (0..ALPHA_LAYERS_COUNT).to_a.join(" ")
normal_layer_ids = (0..NORMAL_LAYERS_COUNT).to_a.join(" ")

dtsi_files = FileList['*.dtsi.erb'].each do |erb|
  dtsi = erb.pathmap('%X')
  dtsi_base = dtsi.pathmap('%X')
  # file dtsi => FileList[erb, "#{dtsi_base}.{json,zmk}", '*.yaml', __FILE__]
  file dtsi => FileList[erb, __FILE__]
  CLEAN.include "#{erb}.tmp"

  dtsi_min = "#{dtsi}.min"
  file dtsi_min => dtsi
  CLOBBER.include dtsi
  CLOBBER.include dtsi_min
end
task :dtsi => dtsi_files

rule '.dtsi' => '.dtsi.erb' do |t| 
  input = File.read(t.source)
    # NOTE: this may shift line numbers, hence dump *.tmp below
    .gsub(/\n(?= *<%(?!=))/, '') # remove leading newline

  template = ERB.new(input, trim_mode: '<>')
  template.filename = t.source + '.tmp'
  File.write(template.filename, input) # for error line numbers

  output = template.result(binding)
    .gsub(/ +$/, '') # remove trailing spaces
    .gsub(/\n+(?= +#(?!define))/, "\n") # tighten #elif
  File.write(t.name, output)
end

rule '.dtsi.min' => '.dtsi' do |t|
  minified = File.read(t.source)
    .gsub(%r{^\s*//(?! ==== ).*}, '') # remove comment lines
    .gsub(%r{(?<=[^\*])//.*}, '') # remove trailing comments
    .gsub(/^\s+/, '') # remove indentation
    .squeeze("\n") # remove blank lines
    .squeeze(' ') # remove extra spaces
  File.write(t.name, minified)
end

file 'glove80.keymap' => ['glove80.keymap.erb', 'custom.dtsi', 'combos.dtsi', 'macros.dtsi', 'mouse.dtsi'] do |t|
  sh "erb #{t.prerequisites[0]} > #{t.name}"
end
CLOBBER.include 'glove80.keymap'
task :keymap => 'glove80.keymap'

# keymap_files = FileList['*.keymap.erb']
# rule '.keymap' => ['.keymap.erb', :dtsi_files] do |t|
  # input = File.read(t.source)
    #NOTE: this may shift line numbers, hence dump *.tmp below
    # .gsub(/\n(?= *<%(?!=))/, '') # remove leading newline
# 
  # template = ERB.new(input, trim_mode: '<>')
  # template.filename = t.source + '.tmp'
  # File.write(template.filename, input) # for error line numbers
# 
  # output = template.result()
    # .gsub(/ +$/, '') # remove trailing spaces
    # .gsub(/\n+(?= +#(?!define))/, "\n") # tighten #elif
  # File.write(t.name, output)
  # CLOBBER.include t.name
# end

  # file 'glove80.keymap' => FileList['glove80.keymap.head', 'keymap.dtsi.min', 'mouse.dtsi.min', 'glove80.keymap.foot'] do |t|
  #   sh "cat #{t.prerequisites.join(' ')} > #{t.name}"
  # end
  # CLOBBER.include 'glove80.keymap'
  # task :keymap => ['glove80.keymap']

task :json => ['keymap.dtsi.min', 'keymap.json'] do |t|
  keymap = JSON.load_file("keymap.json")
  custom = File.read('keymap.dtsi.min')
  combos = File.read('combos.dtsi.min')
  keymap["custom_defined_behaviors"] = custom
  keymap["combos"] = combos
  File.write('glove80.json', JSON.pretty_generate(keymap))
end

#-----------------------------------------------------------------------------
# Graphviz DOT for diagrams
#-----------------------------------------------------------------------------

task :dot => ['define.svg', 'define.json']

file 'define.svg' => 'define.dot' do |t|
  sh "dot -Tsvg #{t.prerequisites[0]} > #{t.name}"
end

file 'define.dot' => ['define.dot.erb', 'keymap.dtsi.min', 'device.dtsi.min'] do |t|
  sh "erb #{t.prerequisites[0]} > #{t.name}"
end

file 'define.json' => ['keymap.dtsi.min', 'device.dtsi.min'] do |t|
  defaults =
    `grep -h -A1 '#ifndef' #{t.prerequisites.join(' ')} | grep '#define'`
    .gsub(/#define (\w+)/, '\1 =')
    .lines.inject({}) do |hash, line|
      setting = line[/\w+/]
      value =
        begin
          eval(line)
        rescue Exception
          warn "#{t.name}: skipped #{line.inspect}"
        end
      hash[setting] = value if value
      hash
    end
  File.write(t.name, JSON.pretty_generate({defaults: defaults}))
end

#-----------------------------------------------------------------------------
# printable layer map diagrams
#-----------------------------------------------------------------------------

layers_pdf = 'README/all-layer-diagrams.pdf'
task :pdf => layers_pdf

layers_pdf_sequence = %w[
  base-layer-diagram-ColemakDH

  cursor-layer-diagram
  number-layer-diagram
  function-layer-diagram

  symbol-layer-diagram
  mouse-layer-diagram
  system-layer-diagram

  emoji-layer-diagram
  world-layer-diagram

  gaming-layer-diagram
  typing-layer-diagram
  repeat-layer-diagram

  lower-layer-diagram
  magic-layer-diagram
  factory-layer-diagram
  base-layer-diagram
]

layer_pngs = Dir["README/{#{layers_pdf_sequence.join(",")}}.png"]

layer_pdfs = layer_pngs.map do |png|
  pdf = png.ext('pdf')
  file pdf => png
  pdf
end
CLEAN.include layer_pdfs

file layers_pdf => layer_pdfs do |t|
  sh 'pdfunite', *t.prerequisites, t.name
end
CLOBBER.include layers_pdf

rule '.pdf' => '.png' do |t|
  sh 'gm', 'convert', t.source, t.name
end

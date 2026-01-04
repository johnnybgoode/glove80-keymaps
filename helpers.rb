
def emit_setting(name, value)
  d = <<~DEF
#define #{name} #{value}
DEF
  return d
end 

def emit_setting_ifndef(name, value)
  d = <<~DEF
<%=
#ifndef #{name}
  #define #{name} #{value}
#endif
  %>
DEF
  return d
end

def resolve_tap_timing(milliseconds) 
  delta = milliseconds - TAPPING_RESOLUTION
  if delta == 0
    "TAPPING_RESOLUTION"
  else
    "(TAPPING_RESOLUTION #{delta > 0 ? "+ #{delta}" : "- #{-delta}"})"
  end
end
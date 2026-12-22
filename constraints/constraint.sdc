# MAC Accelerator - Timing Constraints

# Operating frequency = 50 MHz
create_clock -name clk -period 20.0 [get_ports clk]

# Clock uncertainty
set_clock_uncertainty -setup 0.2 [get_clocks clk]
set_clock_uncertainty -hold 0.1 [get_clocks clk]

# Data and control inputs
set data_inputs [get_ports {a[*] b[*] rst en clear}]

# Input delay constraints
set_input_delay -max 2.0 -clock clk $data_inputs
set_input_delay -min 0.2 -clock clk $data_inputs

# Output delay constraints
set_output_delay -max 2.0 -clock clk [all_outputs]
set_output_delay -min -0.2 -clock clk [all_outputs]

# Input transition time
set_input_transition 0.1 $data_inputs

# Output capacitive load
set_load 0.02 [all_outputs]

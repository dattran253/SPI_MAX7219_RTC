# Clock 100 MHz
set_property -dict {PACKAGE_PIN E3 IOSTANDARD LVCMOS33} [get_ports clk]
create_clock -name sys_clk -period 10.000 [get_ports clk]

# BTN0: reset muc HIGH
set_property -dict {PACKAGE_PIN D9 IOSTANDARD LVCMOS33} [get_ports btn_reset]

# SW0: 0 = F, 1 = gio
set_property -dict {PACKAGE_PIN A8 IOSTANDARD LVCMOS33} [get_ports sw0]

# Bon LED don tren board
set_property -dict {PACKAGE_PIN H5 IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN J5 IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN T9 IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN T10 IOSTANDARD LVCMOS33} [get_ports {led[3]}]

# MAX7219: JA1 = DIN, JA2 = CLK, JA3 = CS/LOAD
set_property -dict {PACKAGE_PIN G13 IOSTANDARD LVCMOS33} [get_ports max_din]
set_property -dict {PACKAGE_PIN B11 IOSTANDARD LVCMOS33} [get_ports max_sclk]
set_property -dict {PACKAGE_PIN A11 IOSTANDARD LVCMOS33} [get_ports max_cs]

# DS3231: JD1 = SCL, JD2 = SDA
set_property -dict {PACKAGE_PIN D4 IOSTANDARD LVCMOS33} [get_ports rtc_scl]
set_property -dict {PACKAGE_PIN D3 IOSTANDARD LVCMOS33} [get_ports rtc_sda]
# Arty A7 configuration bank voltage
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]

# Time adjustment buttons BTN1, BTN2, BTN3
set_property -dict {PACKAGE_PIN C9 IOSTANDARD LVCMOS33} [get_ports btn_hour]
set_property -dict {PACKAGE_PIN B9 IOSTANDARD LVCMOS33} [get_ports btn_minute]
set_property -dict {PACKAGE_PIN B8 IOSTANDARD LVCMOS33} [get_ports btn_second]

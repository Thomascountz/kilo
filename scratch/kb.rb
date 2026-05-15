require 'io/console'

puts "Press Ctrl-D to exit."

$stdin.raw do |stdin|
  # Loop until Ctrl+D (\x04) is pressed
  while (c = stdin.getc) && c != "\x04"
    # Print the raw representation and start a new line
    $stdout.printf "Key: %-8s Hex: 0x%s\r\n", c.inspect, c.unpack1("H*")
  end
end

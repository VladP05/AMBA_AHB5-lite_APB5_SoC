class gpio_seq_item extends uvm_sequence_item;
    `uvm_object_utils(gpio_seq_item)

    rand logic          [7:0]       gpio_in;

    logic               [7:0]       gpio_out;
    logic               [7:0]       gpio_oe;
    logic                           irq;

    function new(string name = "gpio_seq_item");
        super.new(name);
    endfunction
    
endclass : gpio_seq_item
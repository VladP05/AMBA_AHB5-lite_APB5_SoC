class ahb_seq_item extends uvm_sequence_item;
    `uvm_object_utils(ahb_seq_item)

    rand logic       [31:0]     haddr;
    rand logic       [3:0]      hprot;
    rand logic       [2:0]      hsize;
    rand logic                  hnonsec;
    rand logic       [1:0]      htrans;
    rand logic       [31:0]     hwdata;
    rand logic                  hwrite;

    //logic                       hready_out;                        it's always 1 at the end of the sequence, need in declaring it
    logic       [31:0]          hrdata;
    logic                       hresp;

    function new(string name = "ahb_seq_item");
        super.new(name);
    endfunction

    constraint excedded_addr_c{
        haddr inside{[32'h0000_0000 : 32'h4000_0000]};
    }

    constraint prot_c{
        hprot inside{1, 2, 4, 8};
    }

    constraint size_c{
        hsize inside{[0 : 2]};
    }

    constraint addr_alignment_c{
        if(hsize == 3'b001)         haddr[0]    == 0;
        else if(hsize == 3'b010)    haddr[1:0]  == 2'b00;
    }

    constraint trans_perc_c{
        htrans dist{
            2'b00 := 5,
            2'b01 := 5,
            2'b10 := 70,
            2'b11 := 20
        };
    }

endclass : ahb_seq_item
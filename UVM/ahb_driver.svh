class ahb_driver extends uvm_driver #(ahb_seq_item);
    virtual ahb_if vif;
    ahb_seq_item valid_transfers_q[$];

    `uvm_component_utils(ahb_driver)

    function new(string name = "ahb_driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if(!uvm_config_db#(virtual ahb_if)::get(this, "", "vif", vif)) begin
            `uvm_fatal("NO_VIF", {"Virtual interface must be set for:", get_full_name(), ".vif"});
        end
        
    endfunction : build_phase

    virtual task run_phase(uvm_phase phase);
        
        vif.haddr       <= 0;
        vif.hprot       <= 0;
        vif.hsize       <= 0;
        vif.hnonsec     <= 0;
        vif.htrans      <= 0;
        vif.hwdata      <= 0;
        vif.hwrite      <= 0;

        @(posedge vif.rst_n);
        @(posedge vif.clk);

        fork

            forever begin
                seq_item_port.get_next_item(req);
                driver_address_transfer(req);
                seq_item_port.item_done();
            end

            forever begin
                driver_data_transfer();
            end

        join

    endtask : run_phase

    virtual task driver_address_transfer(ahb_seq_item item);
        
        vif.haddr       <= item.haddr;
        vif.hprot       <= item.hprot;
        vif.hsize       <= item.hsize;
        vif.hnonsec     <= item.hnonsec;
        vif.htrans      <= item.htrans;
        vif.hwrite      <= item.hwrite;

        @(posedge vif.clk);
        while(!vif.hready_out) begin
            @(posedge vif.clk);
        end

        if((item.htrans == 2'b10) || (item.htrans == 2'b11)) begin
            valid_transfers_q.push_back(item);
        end

        vif.htrans  <= 2'b00;
    endtask : driver_address_transfer

    virtual task driver_data_transfer();

        ahb_seq_item my_item;

        wait(valid_transfers_q.size() > 0);

        my_item = valid_transfers_q.pop_front();

        if(my_item.hwrite) begin
            vif.hwdata      <= my_item.hwdata;
            @(posedge vif.clk);
            while(!vif.hready_out) begin
                @(posedge vif.clk);
            end
        end else begin
            @(posedge vif.clk);
            while(!vif.hready_out) begin
                @(posedge vif.clk);
            end
            my_item.hrdata      = vif.hrdata;
        end

    endtask : driver_data_transfer

endclass : ahb_driver
interface ahb_if(
    input logic             clk,
    input logic             rst_n
);

    logic       [31:0]      haddr;
    logic       [3:0]       hprot;
    logic       [2:0]       hsize;
    logic                   hnonsec;
    logic       [1:0]       htrans;
    logic       [31:0]      hwdata;
    logic                   hwrite;

    logic                   hready_out;
    logic       [31:0]      hrdata;
    logic                   hresp;
    
endinterface : name_if
`timescale 1ns/1ps

module mac_tb;

    logic clk = 0;
    logic rst;
    logic en;
    logic clear;

    logic signed [15:0] a, b;
    wire signed [39:0] result;

    logic signed [39:0] expected;
    integer errors = 0;

    mac dut (
        .clk(clk),
        .rst(rst),
        .en(en),
        .clear(clear),
        .a(a),
        .b(b),
        .result(result)
    );

    always #10 clk = ~clk;

    task automatic check_mac(
        input logic signed [15:0] x,
        input logic signed [15:0] y,
        input logic enable,
        input logic clr,
        input logic reset
    );

        longint signed temp;

        begin

            @(negedge clk);

            a     = x;
            b     = y;
            en    = enable;
            clear = clr;
            rst   = reset;

            temp = x;
            temp = temp * y;

            if (reset || clr)
                expected = 0;
            else if (enable)
                expected = expected + temp;

            @(posedge clk);
            #1;

            if (result !== expected) begin

                $display(
                    "FAIL a=%0d b=%0d expected=%0d actual=%0d",
                    a, b, expected, result
                );

                errors++;

            end

        end

    endtask

    initial begin

        $dumpfile("mac.vcd");
        $dumpvars(0, mac_tb);

        rst = 1;
        en = 0;
        clear = 0;
        a = 0;
        b = 0;
        expected = 0;

        check_mac(0, 0, 0, 0, 1);

        check_mac(3, 4, 1, 0, 0);
        check_mac(5, 6, 1, 0, 0);
        check_mac(2, 8, 1, 0, 0);

        check_mac(-5, 3, 1, 0, 0);
        check_mac(-10, -4, 1, 0, 0);

        check_mac(100, 200, 0, 0, 0);
        check_mac(0, 0, 1, 1, 0);

        check_mac(32767, 32767, 1, 0, 0);
        check_mac(-32768, -32768, 1, 0, 0);

        repeat (1000) begin

            check_mac(
                $random,
                $random,
                $urandom_range(0, 1),
                0,
                0
            );

        end

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "%0d tests failed", errors);

        $finish;

    end

endmodule

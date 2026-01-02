// 文件名：tb_pingpang_fixed.v
// 功能：乒乓球游戏机测试平台（完全兼容Verilog）
// 日期：2025年

`timescale 1ns/1ns

module tb_pingpang();

    // ========== 测试平台信号定义 ==========
    reg CLK;           // 时钟信号
    reg RST;           // 复位信号
    reg KeyA;          // 玩家A按键
    reg KeyB;          // 玩家B按键
    
    // 待测模块输出信号
    wire [7:0] LED;                // LED显示
    wire [3:0] ScoreA_H;           // A分数十位
    wire [3:0] ScoreA_L;           // A分数个位
    wire [3:0] ScoreB_H;           // B分数十位
    wire [3:0] ScoreB_L;           // B分数个位
    wire [3:0] FaQiu;              // 发球权显示
    wire Speaker;                  // 蜂鸣器
    
    // ========== 实例化待测模块 ==========
    pingpang uut (
        .CLK(CLK),
        .RST(RST),
        .KeyA(KeyA),
        .KeyB(KeyB),
        .LED(LED),
        .ScoreA_H(ScoreA_H),
        .ScoreA_L(ScoreA_L),
        .ScoreB_H(ScoreB_H),
        .ScoreB_L(ScoreB_L),
        .FaQiu(FaQiu),
        .Speaker(Speaker)
    );
    
    // ========== 时钟生成 ==========
    // 生成快速时钟以便仿真（10kHz，周期100μs）
    parameter CLK_PERIOD = 100_000; // 100μs (10kHz)
    
    initial begin
        CLK = 0;
        forever #(CLK_PERIOD/2) CLK = ~CLK;
    end
    
    // ========== 全局变量用于监控 ==========
    reg [7:0] last_score_a;
    reg [7:0] last_score_b;
    
    // ========== 主测试流程 ==========
    initial begin
        // 初始化变量
        last_score_a = 0;
        last_score_b = 0;
        
        $display("========== 乒乓球游戏机仿真测试开始 ==========\n");
        
        // 测试1：系统复位
        test1_reset();
        
        // 测试2：A发球
        test2_a_serve();
        
        // 测试3：观察球移动
        test3_ball_move();
        
        // 测试4：B击球
        test4_b_hit();
        
        // 测试5：观察球反向移动
        test5_ball_reverse();
        
        // 测试6：A击球
        test6_a_hit();
        
        // 测试7：显示最终状态
        test7_final_state();
        
        $display("\n========== 所有测试用例完成 ==========");
        $display("========== 仿真测试结束 ==========");
        #(CLK_PERIOD * 100);
        $stop;
    end
    
    // ========== 测试函数定义 ==========
    
    // 测试1：系统复位
    task test1_reset;
    begin
        $display("=== 测试1: 系统复位 ===");
        RST = 1;
        KeyA = 0;
        KeyB = 0;
        #(CLK_PERIOD * 2);
        RST = 0;
        #(CLK_PERIOD);
        
        $display("  复位后状态检查:");
        $display("    LED: %b (预期: 00000000)", LED);
        $display("    FaQiu: %b (预期: 0000)", FaQiu);
        $display("    A分数: %d%d (预期: 00)", ScoreA_H, ScoreA_L);
        $display("    B分数: %d%d (预期: 00)", ScoreB_H, ScoreB_L);
        
        if (LED == 8'b00000000 && FaQiu == 4'b0000 && 
            {ScoreA_H, ScoreA_L} == 8'b00000000 &&
            {ScoreB_H, ScoreB_L} == 8'b00000000) begin
            $display("  通过 ✓");
        end else begin
            $display("  失败 ✗");
        end
        $display("");
    end
    endtask
    
    // 测试2：A发球
    task test2_a_serve;
    begin
        $display("=== 测试2: A发球 ===");
        KeyA = 1;
        #(CLK_PERIOD);
        KeyA = 0;
        #(CLK_PERIOD * 3);
        
        $display("  A发球后检查:");
        $display("    LED: %b (预期: 10000000)", LED);
        $display("    FaQiu: %b (预期: 0001)", FaQiu);
        
        if (LED == 8'b10000000 && FaQiu == 4'b0001) begin
            $display("  通过 ✓");
        end else begin
            $display("  失败 ✗");
        end
        $display("");
    end
    endtask
    
    // 测试3：观察球移动
    task test3_ball_move;
        integer i;
        reg found;
    begin
        $display("=== 测试3: 观察球移动 ===");
        $display("  观察球从A向B移动...");
        
        found = 0;
        for (i = 0; i < 20; i = i + 1) begin
            #(CLK_PERIOD);
            $display("    时间 %t: LED = %b", $time, LED);
            if (LED == 8'b00001000) begin
                $display("  球到达中间位置 ✓");
                found = 1;
                // 使用disable来退出循环
                disable test3_ball_move;
            end
        end
        
        if (!found) begin
            $display("  警告: 未看到球到达中间位置");
        end
        $display("");
    end
    endtask
    
    // 测试4：B击球
    task test4_b_hit;
    begin
        $display("=== 测试4: B击球 ===");
        $display("  当前LED: %b", LED);
        
        // B击球
        KeyB = 1;
        #(CLK_PERIOD);
        KeyB = 0;
        #(CLK_PERIOD * 3);
        
        $display("  B击球后检查:");
        $display("    LED: %b (应改变方向)", LED);
        
        if (LED == 8'b00000100) begin
            $display("  通过 ✓ (球改变方向)");
        end else begin
            $display("  失败 ✗");
        end
        $display("");
    end
    endtask
    
    // 测试5：观察球反向移动
    task test5_ball_reverse;
        integer i;
        reg found;
    begin
        $display("=== 测试5: 观察球反向移动 ===");
        $display("  观察球从B向A移动...");
        
        found = 0;
        for (i = 0; i < 20; i = i + 1) begin
            #(CLK_PERIOD);
            $display("    时间 %t: LED = %b", $time, LED);
            if (LED == 8'b00001000) begin
                $display("  球到达中间位置 ✓");
                found = 1;
                disable test5_ball_reverse;
            end
        end
        
        if (!found) begin
            $display("  警告: 未看到球到达中间位置");
        end
        $display("");
    end
    endtask
    
    // 测试6：A击球
    task test6_a_hit;
    begin
        $display("=== 测试6: A击球 ===");
        $display("  当前LED: %b", LED);
        
        // A击球
        KeyA = 1;
        #(CLK_PERIOD);
        KeyA = 0;
        #(CLK_PERIOD * 3);
        
        $display("  A击球后检查:");
        $display("    LED: %b (应改变方向)", LED);
        
        if (LED == 8'b00010000) begin
            $display("  通过 ✓ (球改变方向)");
        end else begin
            $display("  失败 ✗");
        end
        $display("");
    end
    endtask
    
    // 测试7：显示最终状态
    task test7_final_state;
    begin
        $display("=== 测试7: 最终状态 ===");
        #(CLK_PERIOD * 5);
        
        $display("  最终状态检查:");
        $display("    LED: %b", LED);
        $display("    A分数: %d%d", ScoreA_H, ScoreA_L);
        $display("    B分数: %d%d", ScoreB_H, ScoreB_L);
        $display("    发球权: %b", FaQiu);
        $display("    蜂鸣器: %b", Speaker);
        
        $display("  测试完成 ✓");
        $display("");
    end
    endtask
    
    // ========== 监控器 ==========
    // 监控分数变化
    always @(posedge CLK) begin
        // 监控分数变化
        if ({ScoreA_H, ScoreA_L} != last_score_a) begin
            $display("[监控] 时间 %t: A分数变化: %d -> %d%d", 
                    $time, last_score_a, ScoreA_H, ScoreA_L);
            last_score_a = {ScoreA_H, ScoreA_L};
        end
        
        if ({ScoreB_H, ScoreB_L} != last_score_b) begin
            $display("[监控] 时间 %t: B分数变化: %d -> %d%d", 
                    $time, last_score_b, ScoreB_H, ScoreB_L);
            last_score_b = {ScoreB_H, ScoreB_L};
        end
    end

endmodule
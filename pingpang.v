// 文件名：pingpang.v
// 模块名：pingpang
// 设计：完整的乒乓球游戏机
module pingpang(
    // 输入
    input CLK,           // 2Hz时钟
    input RST,           // 异步复位
    input KeyA,          // 玩家A击球按键
    input KeyB,          // 玩家B击球按键
    
    // 输出
    output reg [7:0] LED,                // 8个LED显示球的位置
    output reg [3:0] ScoreA_H,           // 玩家A分数十位
    output reg [3:0] ScoreA_L,           // 玩家A分数个位
    output reg [3:0] ScoreB_H,           // 玩家B分数十位
    output reg [3:0] ScoreB_L,           // 玩家B分数个位
    output reg [3:0] FaQiu,              // 发球权显示（1=A, 2=B）
    output reg Speaker                   // 蜂鸣器
);

    // ========== 参数定义 ==========
    parameter CLK_HZ = 2;
    parameter TIMEOUT_CYCLES = 1;
    parameter MAX_SCORE = 15;
    
    // 状态定义
    parameter [2:0]
        S_IDLE      = 3'b000,
        S_A_SERVE   = 3'b001,
        S_A_TO_B    = 3'b010,
        S_B_SERVE   = 3'b011,
        S_B_TO_A    = 3'b100,
        S_GAME_OVER = 3'b101,
        S_A_WAIT    = 3'b110,
        S_B_WAIT    = 3'b111;
    
    // ========== 寄存器定义 ==========
    reg [2:0] state, next_state;
    reg [7:0] next_LED;
    reg [3:0] next_FaQiu;
    reg [3:0] score_a, next_score_a;
    reg [3:0] score_b, next_score_b;
    reg [3:0] timer, next_timer;
    reg next_Speaker;
    reg serving_player;
    reg ball_direction;
    reg game_over_flag;

    // ========== 组合逻辑：计分规则判断 ==========
    wire game_over;
    wire a_wins, b_wins;
    
    assign a_wins = (score_a >= 4'd11) && ((score_a - score_b) >= 4'd2) || (score_a >= 4'd15);
    assign b_wins = (score_b >= 4'd11) && ((score_b - score_a) >= 4'd2) || (score_b >= 4'd15);
    assign game_over = a_wins || b_wins;

    // ========== 状态机时序逻辑 ==========
    always @(posedge CLK or posedge RST) begin
        if (RST) begin
            state <= S_IDLE;
            LED <= 8'b00000000;
            FaQiu <= 4'b0000;
            score_a <= 4'b0000;
            score_b <= 4'b0000;
            Speaker <= 1'b0;
            timer <= 4'b0000;
            serving_player <= 1'b0;
            ball_direction <= 1'b0;
            game_over_flag <= 1'b0;
        end
        else begin
            state <= next_state;
            LED <= next_LED;
            FaQiu <= next_FaQiu;
            score_a <= next_score_a;
            score_b <= next_score_b;
            timer <= next_timer;
            Speaker <= next_Speaker;
            
            if (game_over && !game_over_flag) begin
                game_over_flag <= 1'b1;
            end
            else if (RST || (state == S_IDLE)) begin
                game_over_flag <= 1'b0;
            end
        end
    end

    // ========== 状态机组合逻辑 ==========
    always @(*) begin
        next_state = state;
        next_LED = LED;
        next_FaQiu = FaQiu;
        next_score_a = score_a;
        next_score_b = score_b;
        next_timer = timer;
        next_Speaker = 1'b0;
        
        if (game_over_flag) begin
            next_state = S_GAME_OVER;
            next_FaQiu = (a_wins) ? 4'b0011 : 4'b0100;
            next_Speaker = 1'b1;
        end
        else begin
            case (state)
                S_IDLE: begin
                    next_LED = 8'b00000000;
                    next_FaQiu = 4'b0000;
                    next_timer = 4'b0000;
                    
                    if (KeyA && !KeyB) begin
                        next_state = S_A_SERVE;
                        next_FaQiu = 4'b0001;
                        serving_player = 1'b0;
                        ball_direction = 1'b0;
                        next_Speaker = 1'b1;
                    end
                    else if (KeyB && !KeyA) begin
                        next_state = S_B_SERVE;
                        next_FaQiu = 4'b0010;
                        serving_player = 1'b1;
                        ball_direction = 1'b1;
                        next_Speaker = 1'b1;
                    end
                end
                
                S_A_SERVE: begin
                    next_FaQiu = 4'b0001;
                    next_LED = 8'b10000000;
                    next_state = S_A_TO_B;
                    ball_direction = 1'b0;
                end
                
                S_A_TO_B: begin
                    next_FaQiu = 4'b0001;
                    
                    if (LED == 8'b00000001) begin
                        next_state = S_B_WAIT;
                        next_timer = 4'b0000;
                    end
                    else begin
                        if (KeyB) begin
                            next_state = S_B_TO_A;
                            ball_direction = 1'b1;
                            next_LED = LED << 1;
                            next_Speaker = 1'b1;
                        end
                        else if (KeyA) begin
                            next_state = S_A_SERVE;
                            next_score_b = score_b + 1'b1;
                            next_LED = 8'b00000000;
                            next_Speaker = 1'b1;
                        end
                        else begin
                            next_LED = LED >> 1;
                            next_state = S_A_TO_B;
                        end
                    end
                end
                
                S_B_WAIT: begin
                    next_FaQiu = 4'b0010;
                    
                    if (timer >= TIMEOUT_CYCLES) begin
                        next_score_a = score_a + 1'b1;
                        next_state = S_A_SERVE;
                        next_LED = 8'b00000000;
                        next_Speaker = 1'b1;
                    end
                    else begin
                        next_timer = timer + 1'b1;
                        
                        if (KeyB) begin
                            next_state = S_B_TO_A;
                            ball_direction = 1'b1;
                            next_LED = 8'b00000001;
                            next_Speaker = 1'b1;
                        end
                        else if (KeyA) begin
                            next_state = S_B_SERVE;
                            next_score_b = score_b + 1'b1;
                            next_LED = 8'b00000000;
                            next_Speaker = 1'b1;
                        end
                        else begin
                            next_state = S_B_WAIT;
                        end
                    end
                end
                
                S_B_SERVE: begin
                    next_FaQiu = 4'b0010;
                    next_LED = 8'b00000001;
                    next_state = S_B_TO_A;
                    ball_direction = 1'b1;
                end
                
                S_B_TO_A: begin
                    next_FaQiu = 4'b0010;
                    
                    if (LED == 8'b10000000) begin
                        next_state = S_A_WAIT;
                        next_timer = 4'b0000;
                    end
                    else begin
                        if (KeyA) begin
                            next_state = S_A_TO_B;
                            ball_direction = 1'b0;
                            next_LED = LED >> 1;
                            next_Speaker = 1'b1;
                        end
                        else if (KeyB) begin
                            next_state = S_B_SERVE;
                            next_score_a = score_a + 1'b1;
                            next_LED = 8'b00000000;
                            next_Speaker = 1'b1;
                        end
                        else begin
                            next_LED = LED << 1;
                            next_state = S_B_TO_A;
                        end
                    end
                end
                
                S_A_WAIT: begin
                    next_FaQiu = 4'b0001;
                    
                    if (timer >= TIMEOUT_CYCLES) begin
                        next_score_b = score_b + 1'b1;
                        next_state = S_B_SERVE;
                        next_LED = 8'b00000000;
                        next_Speaker = 1'b1;
                    end
                    else begin
                        next_timer = timer + 1'b1;
                        
                        if (KeyA) begin
                            next_state = S_A_TO_B;
                            ball_direction = 1'b0;
                            next_LED = 8'b10000000;
                            next_Speaker = 1'b1;
                        end
                        else if (KeyB) begin
                            next_state = S_A_SERVE;
                            next_score_a = score_a + 1'b1;
                            next_LED = 8'b00000000;
                            next_Speaker = 1'b1;
                        end
                        else begin
                            next_state = S_A_WAIT;
                        end
                    end
                end
                
                S_GAME_OVER: begin
                    next_FaQiu = (a_wins) ? 4'b0011 : 4'b0100;
                    next_Speaker = 1'b1;
                    
                    if (RST) begin
                        next_state = S_IDLE;
                    end
                end
                
                default: begin
                    next_state = S_IDLE;
                end
            endcase
        end
    end

    // ========== 分数显示逻辑 ==========
    always @(posedge CLK) begin
        // 显示A的分数
        case (score_a)
            4'd0:  {ScoreA_H, ScoreA_L} <= {4'b0000, 4'b0000};
            4'd1:  {ScoreA_H, ScoreA_L} <= {4'b0000, 4'b0001};
            4'd2:  {ScoreA_H, ScoreA_L} <= {4'b0000, 4'b0010};
            4'd3:  {ScoreA_H, ScoreA_L} <= {4'b0000, 4'b0011};
            4'd4:  {ScoreA_H, ScoreA_L} <= {4'b0000, 4'b0100};
            4'd5:  {ScoreA_H, ScoreA_L} <= {4'b0000, 4'b0101};
            4'd6:  {ScoreA_H, ScoreA_L} <= {4'b0000, 4'b0110};
            4'd7:  {ScoreA_H, ScoreA_L} <= {4'b0000, 4'b0111};
            4'd8:  {ScoreA_H, ScoreA_L} <= {4'b0000, 4'b1000};
            4'd9:  {ScoreA_H, ScoreA_L} <= {4'b0000, 4'b1001};
            4'd10: {ScoreA_H, ScoreA_L} <= {4'b0001, 4'b0000};
            4'd11: {ScoreA_H, ScoreA_L} <= {4'b0001, 4'b0001};
            4'd12: {ScoreA_H, ScoreA_L} <= {4'b0001, 4'b0010};
            4'd13: {ScoreA_H, ScoreA_L} <= {4'b0001, 4'b0011};
            4'd14: {ScoreA_H, ScoreA_L} <= {4'b0001, 4'b0100};
            4'd15: {ScoreA_H, ScoreA_L} <= {4'b0001, 4'b0101};
            default: {ScoreA_H, ScoreA_L} <= {4'b0000, 4'b0000};
        endcase
        
        // 显示B的分数
        case (score_b)
            4'd0:  {ScoreB_H, ScoreB_L} <= {4'b0000, 4'b0000};
            4'd1:  {ScoreB_H, ScoreB_L} <= {4'b0000, 4'b0001};
            4'd2:  {ScoreB_H, ScoreB_L} <= {4'b0000, 4'b0010};
            4'd3:  {ScoreB_H, ScoreB_L} <= {4'b0000, 4'b0011};
            4'd4:  {ScoreB_H, ScoreB_L} <= {4'b0000, 4'b0100};
            4'd5:  {ScoreB_H, ScoreB_L} <= {4'b0000, 4'b0101};
            4'd6:  {ScoreB_H, ScoreB_L} <= {4'b0000, 4'b0110};
            4'd7:  {ScoreB_H, ScoreB_L} <= {4'b0000, 4'b0111};
            4'd8:  {ScoreB_H, ScoreB_L} <= {4'b0000, 4'b1000};
            4'd9:  {ScoreB_H, ScoreB_L} <= {4'b0000, 4'b1001};
            4'd10: {ScoreB_H, ScoreB_L} <= {4'b0001, 4'b0000};
            4'd11: {ScoreB_H, ScoreB_L} <= {4'b0001, 4'b0001};
            4'd12: {ScoreB_H, ScoreB_L} <= {4'b0001, 4'b0010};
            4'd13: {ScoreB_H, ScoreB_L} <= {4'b0001, 4'b0011};
            4'd14: {ScoreB_H, ScoreB_L} <= {4'b0001, 4'b0100};
            4'd15: {ScoreB_H, ScoreB_L} <= {4'b0001, 4'b0101};
            default: {ScoreB_H, ScoreB_L} <= {4'b0000, 4'b0000};
        endcase
    end

endmodule
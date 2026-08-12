# mac_screen_record_monitor
monitor mac screen_record program



    事件解剖
    
    
    responsible = com.chiansec.agent (CAZeroTrust, pid 622)  ← 谁发起的
    accessing   = com.apple.system_profiler (pid 10997)       ← 实际干活的
    requesting  = com.apple.sandboxd                           ← 系统沙箱预检
    
    
    关键判据：实际执行"accessing"的是 system_profiler，不是录屏程序。
    
    为什么不是录屏
    
    
    真录屏的 TCC 事件 (对比之前实测):
      accessing = com.apple.screencapture / com.apple.replayd / ScreenCaptureKit 进程
    
    这次的事件:
      accessing = system_profiler (系统信息采集工具)
      → 采集的是: 硬件/软件/显示器型号/序列号等系统信息
    
    
    system_profiler 是 macOS 自带的系统信息工具——奇安信 agent 在用它对这台 Mac 做设备合规检查（采集显示器型号、序列号、系统配置做设备指纹，这是 EPP 终端管控的标准行为，用于"这台机器是不是合规设备"的判定）。采集显示器信息会触发屏幕类 TCC 预检，所以日志落在
    ScreenCapture 类别下——但它并没有捕获屏幕画面。
    
    结论
    
    | 项目             | 判断                                     |
    |------------------|------------------------------------------|
    | 是在录屏吗       | 否——是 system_profiler 系统信息采集      |
    | 奇安信在做什么   | 设备合规检查（显示器/硬件指纹采集）      |
    | 授权结果         | 允许（系统工具采集系统信息是正常授权）   |
    | 有内容泄露风险吗 | 无——采集的是设备型号序列号，不是屏幕画面 |
    
    顺带验证了监控钩子完全正常——正是它实时抓到并解析出了 responsible/accessing/requesting 三层归属，才能做出准确判断。
    
    如果之后日志里出现 accessing=com.apple.screencapture 或 replayd、且 responsible 是 com.chiansec.agent，那才是真的录屏行为

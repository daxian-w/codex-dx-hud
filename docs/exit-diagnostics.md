# 退出追踪 / Exit diagnostics

启用 `DiagnosticsEnabled` 后，应用日志位于 `%LOCALAPPDATA%\CodexRateMonitor\logs`。

- `monitor-start`：版本、PID。
- `exit-requested`：主动退出原因（托盘退出、安装更新、开发实例关闭）。
- `main-exception`、`unhandled-exception`：异常类型、HRESULT、调用方法；不记录异常消息、源码路径或用户内容。
- `unobserved-task-exception`：未观察到的任务异常，仅记录，不改变运行时处理策略。
- `application-exit`、`process-exit`：正常生命周期结束及退出码。
- `session-ending`：Windows 注销/关机会话通知。每条应用日志带 PID，便于区分实例。
- `app-server-output-ended`：额度子进程输出结束时的 PID、代次及当时可获取的退出码。

强制结束进程时，应用自己的退出回调可能无法执行。独立观察脚本 `scripts/observe-monitor-exit.ps1` 启动一个监视器实例并持有其进程句柄，退出后写入 `process-observer.log`。应从独立 Windows 启动代理运行此脚本；脚本会检查自身是否处于 Windows Job 中，避免观察器与应用一同被启动工具清理。日志中的退出码本身不能确定是谁结束了进程。

观察器只等待并记录，不会自动重启。使用前应确认没有其他监视器实例，否则单实例保护会让新实例立即正常退出。观察日志独立于应用的日志轮转；诊断完成后可以停止使用该脚本。

With `DiagnosticsEnabled` enabled, application logs live under `%LOCALAPPDATA%\CodexRateMonitor\logs`. They record explicit exit reasons, fatal exception types, HRESULTs and method names, application/process exit events and available app-server exit codes. Exception messages, source paths and user content are excluded.

Forced termination can bypass in-process handlers. `scripts/observe-monitor-exit.ps1` is a passive external observer that launches the monitor, holds its process handle and writes its final exit code to `process-observer.log`. Launch the script through an independent Windows process broker; it rejects launch inside a Windows Job. Run it only when no other monitor instance exists. The observer does not restart the app. Its log is separate from application log rotation, and an exit code alone cannot identify the process that caused termination.

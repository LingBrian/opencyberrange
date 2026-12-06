# 停止靶场

当你想要在解题之前结束会话、切换到另一个练习，或释放你唯一的活动会话槽位时，请停止靶场。停止会拆除靶场环境并将靶场恢复为可用状态。

## 前置条件

- 一个正在运行的靶场会话。参见[启动靶场](04_Launching_a_Lab.md)。

## 两种停止方式

你可以从两个控件停止，它们运行相同的拆除流程：

- 赛道页靶场行上的红色 **“Stop”** 按钮。
- Active Lab 面板标题栏中的 **“Stop Exercise”** 按钮。

<figure markdown>

![Active Lab 面板控制栏，红色 Stop Exercise 按钮位于会话计时器旁](img/active-lab-stop.png)

<figcaption>Stop Exercise 按钮位于 Active Lab 面板标题栏中，紧邻会话计时器和 +1 Hour 控件。</figcaption>
</figure>

## 步骤

1. 打开 Active Lab 面板，或找到显示你正在运行的会话的靶场行。
2. 点击 **“Stop Exercise”**（或靶场行上的 **“Stop”**）。
3. 确认对话框会询问 “Are you sure you want to stop this exercise?”。点击 OK。
4. 面板清空，靶场恢复为可用状态。如果你从课程启动靶场，你会返回课程页；否则赛道视图会刷新。

**你应当看到：**Active Lab 面板关闭，计时器消失，靶场行再次显示 **“Launch”** 按钮，而不是活动会话。

## 停止并不等于完成

停止靶场不会将其标记为完成。只有正确的 Flag 才会推进你的进度。如果你在提交正确 Flag 之前停止靶场，你会丢失该环境内的任何工作，且靶场保持未完成。

正确的 Flag 也会自动停止靶场。关于自动拆除行为，参见[提交 Flag](07_Submitting_Flags.md)。

下图显示 Stop 相对于启动、解题和到期的位置。

```mermaid
stateDiagram-v2
    [*] --> Available
    Available --> Running: 启动
    Running --> Available: 停止（未完成）
    Running --> Completed: 正确 Flag（自动停止）
    Running --> Expired: 计时器归零
    Expired --> Available: 后台清扫
    Completed --> [*]
```

!!! warning "你的环境会被销毁"
    停止靶场会拆除其容器和网络。靶场内的任何 shell、文件或笔记都会消失。请先把需要的内容复制出去。

!!! note "单一活动会话"
    你一次只能运行一个靶场。停止当前靶场会释放槽位，以便你启动另一个。在一个靶场运行时启动第二个靶场会返回错误 “You already have an active lab session. Please stop it first.”

如果 Stop 按钮没有反应，或者之后无法启动新靶场，参见[靶场启动失败](../07_Troubleshooting/03_Lab_Fails_to_Start.md)。

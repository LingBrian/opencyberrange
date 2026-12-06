# 延长靶场会话

靶场会话默认运行两小时。当你需要更多时间时，**“+1 Hour”** 按钮会为计时器增加一小时。请在计时器归零之前延长，以免你的环境在练习中途被回收。

## 前置条件

- 一个正在运行的靶场。参见[在靶场内工作](06_Working_Inside_a_Lab.md)。

## 增加一小时

1. 在 Active Lab 面板中，观察靠近顶部的倒计时计时器。它以 `HH:MM:SS` 显示剩余时间，并在不足十分钟时变红。
2. 在计时器归零之前，点击 **“+1 Hour”**。平台应用延长期间，按钮显示 “Extending...”。
3. 确认计时器向前跳了一小时。

<figure markdown>

![含会话计时器和 +1 Hour 按钮的 Active Lab 面板控制栏](img/active-lab-extend.png)

<figcaption>会话计时器和 +1 Hour 按钮位于 Active Lab 面板的顶部。</figcaption>
</figure>

**你应当看到：**倒计时增加一小时；如果你此前不足十分钟，警告颜色会清除。

## 说明与边缘情况

!!! warning "在会话到期前延长"
    平台只会延长仍在运行的会话。一旦会话到期，环境会被回收，且 “+1 Hour” 会返回错误，因为没有可延长的活动会话。后台清扫每几分钟回收一次已到期的会话，因此不要指望计时器归零后还有宽限期。参见[时限与过期](../06_Lab_Workflow_Reference/05_Time_Limits_and_Expiration.md)。

!!! note "每次点击恰好增加一小时"
    延长是每次点击固定增加一小时。要增加更多时间，请再次点击 **“+1 Hour”**。

如果你的会话在你能延长之前到期，或比预期更早到期，参见[会话意外到期](../07_Troubleshooting/07_Session_Expired_Unexpectedly.md)。

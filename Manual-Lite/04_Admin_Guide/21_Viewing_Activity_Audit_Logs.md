# 查看活动审计日志

活动日志记录平台上发生的事情：登录、靶场启动、Flag 提交、账户更改和管理操作。在事件复盘或例行审计期间，你可以用它来回答“谁在何时做了什么”。

## 前置条件

- 一个管理员账户。参见[管理员面板概览](01_Admin_Panel_Overview.md)。

## 所在位置

活动日志是 **Monitoring** 的子标签页。打开左侧边栏中的 **Monitoring** 链接（或访问 `/admin?tab=monitoring`），然后点击 **Activity Log** 子标签页。旧的 `?tab=activity` 书签仍会解析到这里。

## 步骤

1. 从边栏打开 **Monitoring**。
2. 点击 **Activity Log** 子标签页。
3. 使用 **All Events** 下拉菜单将视图缩小到单一事件类型，或保留为 All Events。
4. 点击时间段胶囊以限定时间范围：**1h**、**6h**、**24h**、**7d**、**All** 或 **Custom**。Custom 会显示两个日期时间选择器，分别用于起始和结束。
5. 阅读表格。每一行显示 **Time**、**Event**、**User**（操作者）、**Target** 和 **Details**。
6. 使用底部的 **Prev** 和 **Next** 翻页查看结果。

<figure markdown>

![带有事件类型筛选和时间段胶囊的 Monitoring 活动日志表格](img/admin-activity-log.png)

<figcaption>活动日志，包含事件类型下拉菜单、时间段胶囊，以及记录事件的分页表格。</figcaption>
</figure>

## 你应该看到

按时间倒序排列的事件表格。当所选时间范围内没有事件时，表格会显示 “No activity events found.”。

!!! note "诊断事件会被打标签并从统计中排除"
    来自管理诊断的事件带有 **Diagnostics** 标签和灰暗的行样式。平台会将带标签的事件从面向学生的统计中排除，因此一次诊断运行不会虚增某个班级的数字。

!!! note "清除会话历史不会清除活动"
    Sessions 子标签页上的 **Clear History** 按钮仅清除会话记录。活动事件是独立的存储，会保持完好。

# 修改你的密码

任何时候你想换一个新密码，或者平台要求你先修改密码才能继续时，都可以修改密码。同一个表单同时用于主动修改与强制修改。

## 前置条件

- 你知道自己当前的密码。参见[登录](../01_Getting_Started/05_Logging_In.md)。

## 两个入口点

你可以从以下任一位置修改密码：

- 完整的 **Change Password** 页面，当需要修改密码时平台会把你送到这里。
- 你个人资料上的 Change Password 分区。参见[查看你的个人资料](16_Viewing_Your_Profile.md)。

## 步骤

1. 打开 Change Password 页面或个人资料上的该分区。
2. 在 **Current Password** 中，输入你当前登录所用的密码。
3. 在 **New Password** 中，输入你的新密码。
4. 在 **Confirm New Password** 中，再次输入新密码。
5. 点击 **Change Password**。处理期间该按钮显示 “Changing Password...”。

**你应当看到：**一条成功结果。在强制修改之后，你会继续进入平台。每个字段都有一个显示或隐藏的切换开关，让你核对自己输入的内容。

<figure markdown>

![带有当前密码、新密码和确认字段的修改密码表单](img/change-password.png)

<figcaption>修改密码表单接收你的当前密码、一个新密码和一次确认，每项都带有显示或隐藏开关。</figcaption>
</figure>

## 密码规则

你的新密码必须满足以下全部条件：

- 至少 8 个字符。
- 至少一个大写字母。
- 至少一个小写字母。
- 至少一个数字。

满足这些规则的一个示例是 `Range2026#`。在密码中请使用 `#` 而不是 `!`。

## 强制修改

当你的账户被标记为需要修改密码时，平台会把你重定向到 Change Password 页面，并让你停留在那里，直到你设置新密码。横幅显示 “Your password must be changed before you can continue.”。完成该表单即可清除这项要求并继续。

```mermaid
flowchart LR
    A[登录] --> B{是否需要修改密码？}
    B -->|是| C[Change Password 页面]
    C --> D[设置新密码]
    D --> E[继续进入平台]
    B -->|否| E
```

## 错误

| 消息 | 原因 | 修复 |
|---------|-------|-----|
| Current password is incorrect | 当前密码不匹配 | 重新输入你的当前密码 |
| Passwords do not match | 新密码与确认密码不一致 | 在两个新密码字段中输入相同的值 |
| Weak password | 缺少长度或字符类别 | 满足上述四条规则 |

!!! note "提交受速率限制"
    重复尝试会受到限制。如果你在短时间内提交次数过多，请等一分钟后再试。

如果你无法登录以到达此页面，参见[登录问题](../07_Troubleshooting/01_Login_Issues.md)。

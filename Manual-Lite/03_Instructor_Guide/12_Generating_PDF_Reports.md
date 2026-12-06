# 生成 PDF 报告

平台会在课程内三个层级生成带评分的 PDF 报告：整个班级、单个学生、单个作业。你可以用它们来归档成绩、与学生分享进度，或把可打印的记录交给项目协调人。

## 前置条件

- 你拥有该课程，或者你是管理员。
- 学生已完成注册，并且至少有一些可报告的活动。

## 报告类型

| 报告 | 从哪里发起 | 内容 |
|--------|--------------------|----------|
| 全班报告 | 课程 **Reports** 子标签页，**Download Full Class Report (PDF)** | 每名学生一页：得分、尝试次数、提示、时间、成就 |
| 按学生报告 | Students 子标签页，某学生行中的 **Download PDF** | 单个学生的完整明细 |
| 按作业报告 | Assignments 子标签页，作业卡片上的报告按钮 | 某个作业跨学生的结果 |

Ops Center 还可以通过 **Download Report** 控件导出经过筛选的活动报告（PDF 或 CSV）。上面三种课程报告只有 PDF 格式。

## 下载全班报告

1. 在左侧边栏中，选择 **Instructor Panel**。
2. 在 **My Courses** 标签页中，点击该课程。
3. 点击 **Reports** 子标签页。
4. 点击 **Download Full Class Report (PDF)**。

**你应当看到：**报告生成期间按钮显示 **Generating...**，随后浏览器会下载一个 PDF，每名已注册学生一页。

<figure markdown>

![带有全班报告下载按钮的课程管理器 Reports 子标签页](img/course-reports.png)

<figcaption>Reports 子标签页生成一个全班 PDF，每名学生一页。</figcaption>
</figure>

## 下载按学生或按作业报告

- 单个学生：打开 **Students** 子标签页，在该学生行中点击 **Download PDF**。
- 单个作业：打开 **Assignments** 子标签页，点击作业卡片上的报告按钮。参见[创建与管理作业](15_Creating_and_Managing_Assignments.md)。

!!! warning
    PDF 生成器使用的字体只能处理 latin-1 字符集，遇到 Unicode 破折号会失败。如果你设置了自定义的课程名称、作业名称或描述，请用连字符、逗号、冒号或句号代替 en-dash 或 em-dash，否则报告将无法生成。

!!! tip
    报告会包含已遮蔽的内部标识符，但仍会列出学生作业。请在只有授权人员可读取的位置生成和存储报告，不要分享包含真实学生邮箱的 PDF。

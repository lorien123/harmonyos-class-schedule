package com.classschedule.parser;

import com.classschedule.entity.Course;
import com.classschedule.entity.Semester;
import org.htmlunit.WebClient;
import org.htmlunit.html.FrameWindow;
import org.htmlunit.html.*;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * 正方教务系统解析器。
 * 特征：URL含 default2.aspx / default4.aspx / xs_main.aspx，
 * 登录表单有 __VIEWSTATE / __EVENTVALIDATION。
 */
public class ZhengfangParser extends BaseJwcParser {

    private static final Logger log = LoggerFactory.getLogger(ZhengfangParser.class);

    @Override
    public boolean canHandle(String url) {
        String lower = url.toLowerCase();
        return lower.contains("default2.aspx") || lower.contains("default4.aspx")
                || lower.contains("xs_main.aspx") || lower.contains("default.aspx")
                || lower.contains("zhengfang") || lower.contains("zfsoft");
    }

    @Override
    public String getSystemType() { return "zhengfang"; }

    @Override
    public String login(WebClient client, HtmlPage page, String username, String password, String captcha) throws Exception {
        HtmlForm form = findLoginForm(page);
        if (form == null) {
            for (FrameWindow fw : page.getFrames()) {
                HtmlPage frame = (HtmlPage) fw.getEnclosedPage();
                form = findLoginForm(frame);
                if (form != null) { page = frame; break; }
            }
        }
        if (form == null) throw new Exception("正方: 未找到登录表单");

        // 填充用户名
        HtmlElement userInput = findFormInput(form, "txtUserName", "TextBox1", "txt_username", "username", "yhzh");
        if (userInput == null) throw new Exception("正方: 未找到用户名输入框");
        userInput.setAttribute("value", username);

        // 填充密码
        HtmlElement pwdInput = findFormInput(form, "txtPassword", "TextBox2", "txt_password", "password", "yhmm");
        if (pwdInput == null) throw new Exception("正方: 未找到密码输入框");
        pwdInput.setAttribute("value", password);

        // 验证码
        if (captcha != null && !captcha.isBlank()) {
            HtmlElement captchaInput = findFormInput(form, "txtSecretCode", "TextBox3", "txt_code", "captcha", "validateCode");
            if (captchaInput != null) captchaInput.setAttribute("value", captcha);
        }

        // 提交表单
        HtmlElement submitBtn = findSubmitButton(form, "Button1", "btnLogin");
        HtmlPage resultPage;
        if (submitBtn != null) {
            resultPage = submitBtn.click();
        } else {
            resultPage = ((HtmlElement) form.getFirstByXPath("//input[@type='submit']")).click();
        }

        client.waitForBackgroundJavaScript(3000);
        Thread.sleep(1500);
        String pageText = resultPage.asNormalizedText();

        if (pageText.contains("密码错误") || pageText.contains("用户名不存在")
                || pageText.contains("账号不存在") || pageText.contains("登录失败")) {
            throw new Exception("登录失败：用户名或密码错误");
        }
        if (pageText.contains("验证码错误") || pageText.contains("验证码不正确")) {
            throw new Exception("验证码错误");
        }

        String url = resultPage.getUrl().toString();
        if (url.contains("default2.aspx") || url.contains("default4.aspx") || url.contains("default.aspx")) {
            if (needCaptcha(resultPage)) {
                return getCaptchaImage(client, resultPage);
            }
            throw new Exception("登录失败：请检查用户名密码是否正确");
        }

        return null;
    }

    @Override
    public List<Course> parseCourses(WebClient client, HtmlPage page) throws Exception {
        HtmlPage contentPage = page;
        for (FrameWindow fw : page.getFrames()) {
            HtmlPage frame = (HtmlPage) fw.getEnclosedPage();
            String txt = frame.asNormalizedText();
            if (txt.contains("课表") || txt.contains("课程") || txt.contains("星期") || txt.contains("节次")) {
                contentPage = frame;
                break;
            }
        }

        contentPage = navigateToSchedule(client, contentPage);
        client.waitForBackgroundJavaScript(2000);
        Thread.sleep(1000);

        List<Course> courses = new ArrayList<>();
        HtmlTable table = (HtmlTable) contentPage.getFirstByXPath(
                "//table[@id='Table1' or @id='DataGrid1' or contains(@id,'kbtable') or contains(@id,'schedule')]");
        if (table == null) {
            @SuppressWarnings("unchecked")
            List<HtmlTable> tables = (List<HtmlTable>) (List<?>) contentPage.getByXPath("//table");
            int max = 0;
            for (HtmlTable t : tables) {
                if (t.getRows().size() > max) { max = t.getRows().size(); table = t; }
            }
        }

        if (table != null) {
            courses = parseScheduleTable(table);
        }
        return courses;
    }

    private List<Course> parseScheduleTable(HtmlTable table) {
        System.out.println("===== parseScheduleTable 开始 =====");
        List<Course> courses = new ArrayList<>();
        List<HtmlTableRow> rows = table.getRows();
        if (rows.size() < 2) return courses;

        Pattern slotPattern = Pattern.compile("第?(\\d+)[-~至](\\d+)节?");

        for (int rowIdx = 1; rowIdx < rows.size(); rowIdx++) {
            List<HtmlTableCell> cells = rows.get(rowIdx).getCells();
            if (cells.isEmpty()) continue;

            // 从第一列（行标题）解析节次范围
            String rowHeader = cells.get(0).asNormalizedText();
            System.out.println("===== 行标题: " + rowHeader);
            log.info("行标题[{}]: {}", rowIdx, rowHeader);
            int startSlot = rowIdx * 2 + 1;
            int endSlot = rowIdx * 2 + 2;
            Matcher sm = slotPattern.matcher(rowHeader);
            if (sm.find()) {
                startSlot = Integer.parseInt(sm.group(1));
                endSlot = Integer.parseInt(sm.group(2));
                log.info("解析节次: startSlot={}, endSlot={}", startSlot, endSlot);
            } else {
                log.info("未匹配节次，使用默认值: startSlot={}, endSlot={}", startSlot, endSlot);
            }

            for (int colIdx = 1; colIdx < cells.size() && colIdx <= 7; colIdx++) {
                String text = cells.get(colIdx).asNormalizedText();
                if (text.isBlank() || text.equals(" ")) continue;

                String[] parts = text.split("\\n{2,}|\\r\\n{2,}");
                if (parts.length == 1) parts = new String[]{text};

                for (String part : parts) {
                    Course course = parseCourseText(part, colIdx, startSlot, endSlot);
                    if (course != null) courses.add(course);
                }
            }
        }
        return courses;
    }

    private Course parseCourseText(String text, int dayOfWeek, int startSlot, int endSlot) {
        if (text.length() < 3) return null;
        String[] lines = text.split("[\\n\\r]+");
        if (lines.length < 2) return null;

        Course course = new Course();
        course.setDayOfWeek(dayOfWeek);
        course.setName(lines[0].trim());
        course.setStartSlot(startSlot);
        course.setEndSlot(endSlot);

        for (String line : lines) {
            String l = line.trim();
            if (l.contains("教师") || l.contains("老师") || l.contains("任课")) {
                course.setTeacher(l.replaceAll(".*?[：:]", "").trim());
            } else if (l.contains("教室") || l.contains("地点") || l.contains("场地")) {
                course.setClassroom(l.replaceAll(".*?[：:]", "").trim());
            } else if (l.contains("周") && (l.contains("单") || l.contains("双") || l.contains("-"))) {
                parseWeekRange(course, l);
            }
        }

        if (course.getStartWeek() == null) { course.setStartWeek(1); course.setEndWeek(16); }
        if (course.getWeekType() == null) course.setWeekType(0);
        course.setColor("#1E90FF");
        return course;
    }

    @Override
    public Semester parseSemester(HtmlPage page) throws Exception {
        return extractSemesterFromText(page.asNormalizedText());
    }

    private HtmlForm findLoginForm(HtmlPage page) {
        for (HtmlForm form : page.getForms()) {
            String html = form.asXml().toLowerCase();
            if (html.contains("password") || html.contains("密码")) return form;
        }
        return page.getForms().isEmpty() ? null : page.getForms().get(0);
    }

    private HtmlElement findFormInput(HtmlForm form, String... ids) {
        for (String id : ids) {
            try {
                HtmlElement el = form.getFirstByXPath(".//input[@id='" + id + "' or @name='" + id + "']");
                if (el != null) return el;
            } catch (Exception ignored) {}
        }
        return null;
    }

    private HtmlElement findSubmitButton(HtmlForm form, String... ids) {
        for (String id : ids) {
            try {
                HtmlElement el = form.getFirstByXPath(".//input[@id='" + id + "' or @name='" + id + "']");
                if (el != null) return el;
            } catch (Exception ignored) {}
        }
        try {
            return form.getFirstByXPath(".//input[contains(@value,'登录') or contains(@value,'登')]");
        } catch (Exception ignored) {}
        return null;
    }
}

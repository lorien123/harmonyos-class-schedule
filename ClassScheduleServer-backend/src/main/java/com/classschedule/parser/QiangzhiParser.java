package com.classschedule.parser;

import com.classschedule.entity.Course;
import com.classschedule.entity.Semester;
import org.htmlunit.WebClient;
import org.htmlunit.html.*;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * 强智教务系统解析器。
 * 特征：URL含 /jsxsd/ 或 /student/，登录字段 userAccount / userPassword / RANDOMCODE。
 */
public class QiangzhiParser extends BaseJwcParser {

    private static final Logger log = LoggerFactory.getLogger(QiangzhiParser.class);

    @Override
    public boolean canHandle(String url) {
        String lower = url.toLowerCase();
        return lower.contains("jsxsd") || lower.contains("qiangzhi")
                || lower.contains("qzsoft") || lower.contains("/student/");
    }

    @Override
    public String getSystemType() { return "qiangzhi"; }

    @Override
    public String login(WebClient client, HtmlPage page, String username, String password, String captcha) throws Exception {
        HtmlForm form = findLoginForm(page);
        if (form == null) throw new Exception("强智: 未找到登录表单");

        HtmlElement userInput = findFormInput(form, "userAccount", "USER_ACCOUNT", "username", "userName", "account");
        if (userInput == null) throw new Exception("强智: 未找到用户名输入框");
        userInput.setAttribute("value", username);

        HtmlElement pwdInput = findFormInput(form, "userPassword", "USER_PASSWORD", "password", "passWord", "pwd");
        if (pwdInput == null) throw new Exception("强智: 未找到密码输入框");
        pwdInput.setAttribute("value", password);

        if (captcha != null && !captcha.isBlank()) {
            HtmlElement captchaInput = findFormInput(form, "RANDOMCODE", "randomCode", "validateCode", "captcha");
            if (captchaInput != null) captchaInput.setAttribute("value", captcha);
        }

        HtmlElement submitBtn = form.getFirstByXPath(".//button[@type='submit']");
        if (submitBtn == null) submitBtn = form.getFirstByXPath(".//input[@type='submit']");
        if (submitBtn == null) {
            List<HtmlInput> loginButtons = form.getInputsByValue("登录");
            if (loginButtons.isEmpty()) throw new Exception("强智: 未找到登录按钮");
            submitBtn = loginButtons.get(0);
        }
        HtmlPage resultPage = submitBtn.click();

        client.waitForBackgroundJavaScript(3000);
        Thread.sleep(1500);
        String pageText = resultPage.asNormalizedText();

        if (pageText.contains("密码错误") || pageText.contains("用户名或密码错误")
                || pageText.contains("账号或密码错误") || pageText.contains("用户名不存在")) {
            throw new Exception("登录失败：用户名或密码错误");
        }
        if (pageText.contains("验证码错误") || pageText.contains("验证码不正确")) {
            throw new Exception("验证码错误");
        }
        return null;
    }

    @Override
    public List<Course> parseCourses(WebClient client, HtmlPage page) throws Exception {
        HtmlPage contentPage = navigateToSchedule(client, page);
        client.waitForBackgroundJavaScript(2000);
        Thread.sleep(1000);

        List<Course> courses = new ArrayList<>();
        HtmlTable table = (HtmlTable) contentPage.getFirstByXPath(
                "//table[contains(@id,'kbtable') or contains(@id,'schedule') or contains(@class,'kbtable') or contains(@class,'schedule')]");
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

        if (courses.isEmpty()) {
            List<HtmlElement> cards = new ArrayList<>();
            cards.addAll(contentPage.getByXPath("//div[contains(@class,'kbcontent') or contains(@class,'course-item') or contains(@class,'kbinfo')]"));
            for (HtmlElement card : cards) {
                Course course = parseCourseText(card.asNormalizedText(), 1, 1, 2);
                if (course != null) courses.add(course);
            }
        }
        return courses;
    }

    private List<Course> parseScheduleTable(HtmlTable table) {
        List<Course> courses = new ArrayList<>();
        List<HtmlTableRow> rows = table.getRows();

        Pattern slotPattern = Pattern.compile("第?(\\d+)[-~至](\\d+)节?");

        for (int rowIdx = 1; rowIdx < rows.size(); rowIdx++) {
            List<HtmlTableCell> cells = rows.get(rowIdx).getCells();
            if (cells.isEmpty()) continue;

            String rowHeader = cells.get(0).asNormalizedText();
            int startSlot = rowIdx * 2 + 1;
            int endSlot = rowIdx * 2 + 2;
            Matcher sm = slotPattern.matcher(rowHeader);
            if (sm.find()) {
                startSlot = Integer.parseInt(sm.group(1));
                endSlot = Integer.parseInt(sm.group(2));
            }

            for (int colIdx = 1; colIdx < cells.size() && colIdx <= 7; colIdx++) {
                String text = cells.get(colIdx).asNormalizedText();
                if (text.isBlank() || text.equals(" ")) continue;
                Course course = parseCourseText(text, colIdx, startSlot, endSlot);
                if (course != null) courses.add(course);
            }
        }
        return courses;
    }

    private Course parseCourseText(String text, int dayOfWeek, int startSlot, int endSlot) {
        String[] lines = text.split("[\\n\\r]+");
        if (lines.length < 2) return null;

        Course course = new Course();
        course.setName(lines[0].trim());
        course.setDayOfWeek(dayOfWeek);
        course.setStartSlot(startSlot);
        course.setEndSlot(endSlot);

        for (String line : lines) {
            String l = line.trim();
            if (l.startsWith("教师") || l.startsWith("老师")) {
                course.setTeacher(l.substring(2).trim());
            } else if (l.startsWith("教室") || l.startsWith("地点")) {
                course.setClassroom(l.substring(2).trim());
            } else if (l.contains("周")) {
                parseWeekRange(course, l);
            }
        }
        if (course.getTeacher() == null && lines.length > 1) {
            String s = lines[1].trim();
            if (!s.contains("周") && !s.contains("教室")) course.setTeacher(s);
        }
        if (course.getClassroom() == null && lines.length > 2) {
            String s = lines[2].trim();
            if (!s.contains("周")) course.setClassroom(s);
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
}

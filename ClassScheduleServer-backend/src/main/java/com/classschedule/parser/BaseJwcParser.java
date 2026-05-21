package com.classschedule.parser;

import com.classschedule.entity.Course;
import com.classschedule.entity.Semester;
import org.htmlunit.WebClient;
import org.htmlunit.html.*;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.URL;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Base64;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public abstract class BaseJwcParser implements JwcParser {

    protected final Logger log = LoggerFactory.getLogger(getClass());

    /** 查找 src 包含验证码关键词的 img 元素，下载图片并返回 Base64 */
    @Override
    public String getCaptchaImage(WebClient client, HtmlPage page) {
        try {
            List<HtmlImage> imgs = page.getByXPath("//img[contains(@src,'captcha') or contains(@src,'checkcode') or contains(@src,'validatecode') or contains(@src,'yzm') or contains(@src,'Captcha') or contains(@src,'CheckCode') or contains(@src,'ValidateCode') or contains(@src,'code')]");
            // 扩大搜索
            if (imgs.isEmpty()) {
                imgs = page.getByXPath("//img");
                // 过滤：取可能为验证码的（尺寸较小、src不常见）
                for (HtmlImage img : imgs) {
                    String src = img.getSrcAttribute();
                    if (src != null && !src.isEmpty() && !src.startsWith("data:") && !src.endsWith(".png") && !src.endsWith(".gif") && !src.endsWith(".jpg")) {
                        continue;
                    }
                    if (src != null && (src.contains("code") || src.contains("yzm") || src.contains("captcha") || src.contains("check"))) {
                        return downloadImageAsBase64(client, page, img);
                    }
                }
                return null;
            }
            return downloadImageAsBase64(client, page, imgs.get(0));
        } catch (Exception e) {
            log.warn("获取验证码图片失败: {}", e.getMessage());
            return null;
        }
    }

    @Override
    public boolean needCaptcha(HtmlPage page) {
        // 检查是否有验证码输入框
        List<HtmlElement> inputs = new ArrayList<>();
        inputs.addAll(page.getByXPath("//input[contains(@id,'captcha') or contains(@id,'checkcode') or contains(@id,'yzm') or contains(@id,'code') or contains(@id,'Captcha') or contains(@id,'CheckCode') or contains(@id,'ValidateCode') or contains(@name,'captcha') or contains(@name,'checkcode') or contains(@name,'yzm') or contains(@name,'RANDOMCODE') or contains(@placeholder,'验证码') or contains(@placeholder,'验证')]"));
        inputs.addAll(page.getByXPath("//input[contains(@id,'SecretCode') or contains(@id,'txtCode') or contains(@id,'TextBox3')]"));
        inputs.addAll(page.getByXPath("//input[contains(@name,'SecretCode') or contains(@name,'txtCode')]"));
        for (HtmlElement input : inputs) {
            if (input.isDisplayed()) return true;
        }
        // 检查是否有验证码图片且可见
        List<HtmlImage> imgs = page.getByXPath("//img[contains(@src,'captcha') or contains(@src,'checkcode') or contains(@src,'validatecode') or contains(@src,'yzm')]");
        for (HtmlImage img : imgs) {
            if (img.isDisplayed()) return true;
        }
        return false;
    }

    /** 尝试点击课表相关链接 */
    protected HtmlPage navigateToSchedule(WebClient client, HtmlPage page) throws Exception {
        String[] linkTexts = {"学生课表查询", "我的课表", "个人课表", "课表查询",
                "学期理论课表", "班级课表查询", "学生个人课表", "课程表"};
        for (String text : linkTexts) {
            try {
                HtmlAnchor anchor = page.getFirstByXPath("//a[contains(text(),'" + text + "')]");
                if (anchor != null) {
                    return anchor.click();
                }
            } catch (Exception ignored) {}
        }

        // 尝试 href 关键词匹配
        List<HtmlAnchor> anchors = page.getAnchors();
        for (HtmlAnchor a : anchors) {
            String href = a.getHrefAttribute();
            if (href != null && (href.contains("kbcx") || href.contains("xskb")
                    || href.contains("xsgrkb") || href.contains("course")
                    || href.contains("schedule"))) {
                return a.click();
            }
        }
        return page;
    }

    /** 从页面文本提取学期信息 */
    protected Semester extractSemesterFromText(String pageText) {
        Semester semester = new Semester();
        Pattern yearPattern = Pattern.compile("(\\d{4})\\s*[-–学年至]\\s*(\\d{4})?");
        Matcher ym = yearPattern.matcher(pageText);
        if (ym.find()) {
            String year1 = ym.group(1);
            String year2 = ym.group(2) != null ? ym.group(2) : String.valueOf(Integer.parseInt(year1) + 1);
            boolean isFirst = pageText.contains("第一") || pageText.contains("秋季") || pageText.contains("上学期");
            semester.setName(year1 + "-" + year2 + "学年" + (isFirst ? "第一学期" : "第二学期"));
        } else {
            semester.setName("未知学期");
        }
        // 尝试提取日期
        Pattern datePattern = Pattern.compile("(\\d{4}[-/]\\d{1,2}[-/]\\d{1,2})");
        Matcher dm = datePattern.matcher(pageText);
        List<LocalDate> dates = new ArrayList<>();
        while (dm.find() && dates.size() < 2) {
            try {
                dates.add(LocalDate.parse(dm.group(1).replace("/", "-"), DateTimeFormatter.ofPattern("yyyy-MM-dd")));
            } catch (Exception ignored) {}
        }
        if (dates.size() >= 2) {
            semester.setStartDate(dates.get(0));
            semester.setEndDate(dates.get(1));
        } else if (semester.getName().contains("第一学期")) {
            semester.setStartDate(LocalDate.of(Integer.parseInt(semester.getName().substring(0, 4)), 9, 1));
            semester.setEndDate(LocalDate.of(Integer.parseInt(semester.getName().substring(5, 9)), 1, 15));
        } else if (semester.getName().contains("第二学期")) {
            semester.setStartDate(LocalDate.of(Integer.parseInt(semester.getName().substring(5, 9)), 2, 15));
            semester.setEndDate(LocalDate.of(Integer.parseInt(semester.getName().substring(5, 9)), 7, 5));
        }
        return semester;
    }

    /** 解析周次范围文本 */
    protected void parseWeekRange(Course course, String text) {
        if (text == null || text.isBlank()) return;
        int weekType = 0;
        String range = text.replace("周", "").trim();

        if (range.contains("(单)") || range.contains("单")) {
            weekType = 1;
            range = range.replace("(单)", "").replace("单", "").trim();
        } else if (range.contains("(双)") || range.contains("双")) {
            weekType = 2;
            range = range.replace("(双)", "").replace("双", "").trim();
        }
        course.setWeekType(weekType);

        if (range.contains("-")) {
            String[] parts = range.split("-");
            try {
                course.setStartWeek(Integer.parseInt(parts[0].trim()));
                course.setEndWeek(Integer.parseInt(parts[1].trim()));
            } catch (NumberFormatException e) {
                course.setStartWeek(1);
                course.setEndWeek(16);
            }
        } else if (range.matches("\\d+")) {
            int week = Integer.parseInt(range);
            course.setStartWeek(week);
            course.setEndWeek(week);
        }
    }

    /** 下载 img 元素的图片并返回 Base64 编码 */
    protected String downloadImageAsBase64(WebClient client, HtmlPage page, HtmlImage img) {
        try {
            String src = img.getSrcAttribute();
            if (src == null || src.isEmpty()) return null;

            URL imgUrl;
            if (src.startsWith("http://") || src.startsWith("https://")) {
                imgUrl = new URL(src);
            } else {
                imgUrl = page.getUrl().toURI().resolve(src).toURL();
            }

            // 使用当前 client 携带 cookie 请求图片
            java.net.HttpURLConnection conn = (java.net.HttpURLConnection) imgUrl.openConnection();
            conn.setRequestProperty("Cookie", getCookieHeader(client));
            conn.setRequestProperty("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36");
            conn.setConnectTimeout(5000);
            conn.setReadTimeout(5000);
            conn.connect();

            try (InputStream is = conn.getInputStream();
                 ByteArrayOutputStream bos = new ByteArrayOutputStream()) {
                byte[] buf = new byte[4096];
                int n;
                while ((n = is.read(buf)) != -1) bos.write(buf, 0, n);
                return "data:image/" + (src.endsWith(".gif") ? "gif" : "png") + ";base64," + Base64.getEncoder().encodeToString(bos.toByteArray());
            }
        } catch (Exception e) {
            log.warn("下载验证码图片失败: {}", e.getMessage());
            return null;
        }
    }

    protected String getCookieHeader(WebClient client) {
        StringBuilder sb = new StringBuilder();
        for (org.htmlunit.util.Cookie c : client.getCookieManager().getCookies()) {
            if (sb.length() > 0) sb.append("; ");
            sb.append(c.getName()).append("=").append(c.getValue());
        }
        return sb.toString();
    }
}

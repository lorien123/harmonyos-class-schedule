package com.classschedule.parser;

import com.classschedule.entity.Course;
import com.classschedule.entity.Semester;
import org.htmlunit.Page;
import org.htmlunit.UnexpectedPage;
import org.htmlunit.WebClient;
import org.htmlunit.html.*;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import javax.crypto.Cipher;
import java.io.InputStream;
import java.io.OutputStream;
import java.math.BigInteger;
import java.net.HttpURLConnection;
import java.net.URI;
import java.net.URL;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.security.KeyFactory;
import java.security.interfaces.RSAPublicKey;
import java.security.spec.RSAPublicKeySpec;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Base64;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * 新版正方教务系统 V5 解析器（jwglxt 路径）。
 * 登录使用纯 Java HttpURLConnection（与 curl 等价），可靠处理 cookie/session。
 * 课表解析使用 HtmlUnit WebClient。
 */
public class ZhengfangV5Parser extends BaseJwcParser {

    private static final Logger log = LoggerFactory.getLogger(ZhengfangV5Parser.class);

    private String jsessionid;
    private String modulus;
    private String exponent;

    /** API 解析出的学年和学期代码 */
    private String resolvedXnm;
    private String resolvedXqm;

    /** 前端传入的目标学期（可选） */
    private String requestedXnm;
    private String requestedXqm;

    @Override
    public void setRequestedSemester(String xnm, String xqm) {
        this.requestedXnm = xnm;
        this.requestedXqm = xqm;
    }

    @Override
    public boolean canHandle(String url) {
        String lower = url.toLowerCase();
        return lower.contains("jwglxt") || lower.contains("zftal-ui")
                || lower.contains("zfsoft") || lower.contains("login_slogin");
    }

    @Override
    public String getSystemType() { return "zhengfang_v5"; }

    @Override
    public String login(WebClient client, HtmlPage page, String username, String password, String captcha) throws Exception {
        String loginPageUrl = page.getUrl().toString();
        String basePath = extractBasePath(loginPageUrl);

        // 1. HTTP 获取 RSA 公钥（用 java.net 可靠获取）
        String keyUrl = basePath + "/xtgl/login_getPublicKey.html?time=" + System.currentTimeMillis();
        String keyJson = httpGet(keyUrl, loginPageUrl);
        this.modulus = jsonUnescape(extractJsonValue(keyJson, "modulus"));
        this.exponent = jsonUnescape(extractJsonValue(keyJson, "exponent"));
        if (modulus == null || exponent == null) {
            throw new Exception("正方V5: 无法获取RSA公钥, 响应=" + keyJson.substring(0, 200));
        }
        log.info("正方V5: RSA公钥就绪, modulus长度={}", modulus.length());

        // 2. RSA 加密密码
        String encryptedPwd = rsaEncrypt(password);

        // 3. 用 HtmlUnit WebClient POST 表单（自动管理 session/cookie）
        String csrfToken = extractCsrfToken(page);
        String loginAction = basePath + "/xtgl/login_slogin.html?time=" + System.currentTimeMillis();
        StringBuilder postBody = new StringBuilder();
        postBody.append("csrftoken=").append(csrfToken);
        postBody.append("&language=zh_CN");
        postBody.append("&yhm=").append(urlEncode(username));
        postBody.append("&mm=").append(urlEncode(encryptedPwd));
        postBody.append("&mm=").append(urlEncode(encryptedPwd));
        if (captcha != null && !captcha.isBlank()) {
            postBody.append("&yzm=").append(urlEncode(captcha));
        }

        org.htmlunit.WebRequest loginReq = new org.htmlunit.WebRequest(
                new java.net.URL(loginAction), org.htmlunit.HttpMethod.POST);
        loginReq.setRequestBody(postBody.toString());
        loginReq.setAdditionalHeader("Content-Type", "application/x-www-form-urlencoded");
        loginReq.setAdditionalHeader("Referer", loginPageUrl);
        loginReq.setAdditionalHeader("Accept", "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8");
        loginReq.setAdditionalHeader("Origin", basePath.substring(0, basePath.indexOf("/", 8) > 0 ? basePath.indexOf("/", 8) : basePath.length()));
        loginReq.setAdditionalHeader("Upgrade-Insecure-Requests", "1");

        log.info("正方V5: WebClient POST登录 {}", loginAction);
        HtmlPage resultPage = client.getPage(loginReq);
        client.waitForBackgroundJavaScript(5000);
        Thread.sleep(1500);

        String currentUrl = resultPage.getUrl().toString();
        String pageText = resultPage.asNormalizedText();
        log.info("正方V5: 登录结果URL={}", currentUrl);

        // 4. 检查结果
        if (pageText.contains("密码错误") || pageText.contains("用户不存在")
                || pageText.contains("账号或密码") || pageText.contains("用户名或密码错误")) {
            throw new Exception("登录失败：用户名或密码错误");
        }
        if (currentUrl.contains("login_slogin") || currentUrl.contains("/login")) {
            log.warn("正方V5: 仍在登录页");
            throw new Exception("登录失败：请检查用户名和密码是否正确");
        }

        log.info("正方V5: 登录成功！");
        return null;
    }

    @Override
    public List<Course> parseCourses(WebClient client, HtmlPage page) throws Exception {
        String basePath = extractBasePath(page.getUrl().toString());
        List<Course> courses;

        // 优先：直接 POST API 获取 JSON 数据（无需 JS 渲染，最快最可靠）
        log.info("正方V5: 尝试API方式获取课表, basePath={}", basePath);
        courses = fetchScheduleViaApi(client, basePath);
        if (!courses.isEmpty()) {
            log.info("正方V5: API方式成功获取 {} 门课程", courses.size());
            return courses;
        }

        // API 无数据，尝试 HTML 页面渲染
        String kbcxUrl = basePath + "/kbcx/xskbcx_cxXsKb.html?gnmkdm=N2151";
        log.info("正方V5: API无数据，尝试HTML页面 {}", kbcxUrl);
        Page resultPage = client.getPage(kbcxUrl);
        client.waitForBackgroundJavaScript(3000);
        Thread.sleep(1000);

        if (resultPage instanceof UnexpectedPage) {
            String json = ((UnexpectedPage) resultPage).getWebResponse().getContentAsString();
            String contentType = ((UnexpectedPage) resultPage).getWebResponse().getContentType();
            log.info("正方V5: 课表页面返回非HTML(Content-Type={}), JSON长度={}", contentType, json.length());
            courses = parseApiResponse(json);
        } else {
            courses = parseScheduleFromPage((HtmlPage) resultPage);
        }

        if (courses.isEmpty()) {
            log.info("正方V5: 课表为空，尝试旧版页面");
            String oldUrl = basePath + "/kbcx/xskbcx_cxXskbcxIndex.html?gnmkdm=N2151";
            Page oldResult = client.getPage(oldUrl);
            client.waitForBackgroundJavaScript(3000);
            Thread.sleep(1000);
            if (oldResult instanceof UnexpectedPage) {
                String json = ((UnexpectedPage) oldResult).getWebResponse().getContentAsString();
                log.info("正方V5: 旧版页面也返回非HTML, JSON长度={}", json.length());
                courses = parseApiResponse(json);
            } else {
                courses = parseScheduleFromPage((HtmlPage) oldResult);
            }
        }

        return courses;
    }

    // ===== HTTP 工具方法（纯 Java，不用 HtmlUnit） =====

    private String httpGet(String url, String referer) throws Exception {
        HttpURLConnection conn = (HttpURLConnection) new URL(url).openConnection();
        conn.setRequestMethod("GET");
        conn.setRequestProperty("Accept", "application/json, text/javascript, */*; q=0.01");
        conn.setRequestProperty("X-Requested-With", "XMLHttpRequest");
        conn.setRequestProperty("Referer", referer);
        conn.setRequestProperty("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36");
        if (jsessionid != null) {
            conn.setRequestProperty("Cookie", "JSESSIONID=" + jsessionid);
        }
        conn.setConnectTimeout(10000);
        conn.setReadTimeout(10000);
        conn.setInstanceFollowRedirects(false);

        int code = conn.getResponseCode();
        // 不在 httpGet 中更新 JSESSIONID，避免 RSA 请求覆盖原始 session

        try (InputStream is = (code >= 200 && code < 300) ? conn.getInputStream() : conn.getErrorStream()) {
            if (is == null) return "";
            return new String(is.readAllBytes(), StandardCharsets.UTF_8);
        }
    }

    private String httpPost(String url, String body, String referer) throws Exception {
        HttpURLConnection conn = (HttpURLConnection) new URL(url).openConnection();
        conn.setRequestMethod("POST");
        conn.setDoOutput(true);
        conn.setRequestProperty("Content-Type", "application/x-www-form-urlencoded");
        conn.setRequestProperty("Accept", "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8");
        conn.setRequestProperty("Referer", referer);
        conn.setRequestProperty("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36");
        conn.setRequestProperty("Origin", extractBasePath(referer));
        if (jsessionid != null) {
            conn.setRequestProperty("Cookie", "JSESSIONID=" + jsessionid);
        }
        conn.setConnectTimeout(10000);
        conn.setReadTimeout(10000);
        conn.setInstanceFollowRedirects(false);

        try (OutputStream os = conn.getOutputStream()) {
            os.write(body.getBytes(StandardCharsets.UTF_8));
        }

        int code = conn.getResponseCode();
        log.info("正方V5: 登录POST响应码={}", code);
        updateSessionFromCookies(conn);

        // 302 表示登录成功（重定向到主页）
        if (code == 302 || code == 301) {
            String location = conn.getHeaderField("Location");
            log.info("正方V5: 登录返回302, Location={}", location);
            // 跟随重定向获取主页
            if (location != null) {
                return httpGetFollowRedirect(location, url);
            }
            return "";
        }

        try (InputStream is = (code >= 200 && code < 300) ? conn.getInputStream() : conn.getErrorStream()) {
            if (is == null) return "";
            return new String(is.readAllBytes(), StandardCharsets.UTF_8);
        }
    }

    private String httpGetFollowRedirect(String url, String referer) throws Exception {
        HttpURLConnection conn = (HttpURLConnection) new URL(url).openConnection();
        conn.setRequestMethod("GET");
        conn.setRequestProperty("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36");
        conn.setRequestProperty("Referer", referer);
        if (jsessionid != null) {
            conn.setRequestProperty("Cookie", "JSESSIONID=" + jsessionid);
        }
        conn.setInstanceFollowRedirects(true);
        conn.setConnectTimeout(10000);
        conn.setReadTimeout(10000);

        updateSessionFromCookies(conn);
        try (InputStream is = conn.getInputStream()) {
            return new String(is.readAllBytes(), StandardCharsets.UTF_8);
        }
    }

    /** 从响应头 Set-Cookie 更新 JSESSIONID */
    private void updateSessionFromCookies(HttpURLConnection conn) {
        String setCookie = conn.getHeaderField("Set-Cookie");
        if (setCookie != null) {
            Matcher m = Pattern.compile("JSESSIONID=([^;]+)").matcher(setCookie);
            if (m.find()) {
                String newId = m.group(1);
                if (!newId.equals(jsessionid)) {
                    jsessionid = newId;
                    log.info("正方V5: JSESSIONID更新为 {}", jsessionid.substring(0, Math.min(10, jsessionid.length())) + "...");
                }
            }
        }
    }

    // ===== RSA 加密 =====

    /** 尝试用 HtmlUnit JS 引擎执行 RSA 加密（与浏览器完全一致） */
    private String rsaEncryptViaJs(WebClient client, HtmlPage page, String password) {
        try {
            client.waitForBackgroundJavaScript(5000);
            Thread.sleep(500);

            // 检查全局变量 modulus/exponent 是否已被 $.getJSON 设置
            Object modObj = page.executeJavaScript("modulus").getJavaScriptResult();
            if (modObj == null || "undefined".equals(String.valueOf(modObj))) {
                log.info("正方V5: JS全局变量modulus未就绪");
                return null;
            }

            // 先把明文密码填入 mm 输入框（JS 从 input 读取，避免转义问题）
            DomElement mmInput = page.getElementById("mm");
            if (mmInput != null) mmInput.setAttribute("value", password);

            // 用页面上已加载的 RSA + base64 库加密
            String js = "(function(){" +
                "var k=new RSAKey();" +
                "k.setPublic(b64tohex(modulus),b64tohex(exponent));" +
                "return hex2b64(k.encrypt($('#mm').val()));" +
                "})();";
            Object result = page.executeJavaScript(js).getJavaScriptResult();
            if (result != null && !"undefined".equals(String.valueOf(result))) {
                String encrypted = result.toString();
                if (encrypted.length() > 20) {
                    log.info("正方V5: JS RSA加密成功, 长度={}", encrypted.length());
                    return encrypted;
                }
            }
            log.info("正方V5: JS RSA返回异常: {}", result);
        } catch (Exception e) {
            log.warn("正方V5: JS RSA加密失败: {}", e.getMessage());
        }
        return null;
    }

    private String rsaEncrypt(String password) throws Exception {
        if (modulus == null || exponent == null) return password;
        BigInteger mod = new BigInteger(base64ToHex(modulus), 16);
        BigInteger exp = new BigInteger(base64ToHex(exponent), 16);

        KeyFactory keyFactory = KeyFactory.getInstance("RSA");
        RSAPublicKeySpec keySpec = new RSAPublicKeySpec(mod, exp);
        RSAPublicKey pubKey = (RSAPublicKey) keyFactory.generatePublic(keySpec);

        Cipher cipher = Cipher.getInstance("RSA/ECB/PKCS1Padding");
        cipher.init(Cipher.ENCRYPT_MODE, pubKey);
        byte[] encrypted = cipher.doFinal(password.getBytes(StandardCharsets.UTF_8));
        return Base64.getEncoder().encodeToString(encrypted);
    }

    private String base64ToHex(String b64) {
        byte[] bytes = Base64.getDecoder().decode(b64);
        StringBuilder sb = new StringBuilder();
        for (byte b : bytes) sb.append(String.format("%02x", b & 0xFF));
        return sb.toString();
    }

    // ===== 课表 API 请求 =====

    private List<Course> fetchScheduleViaApi(WebClient client, String basePath) throws Exception {
        List<Course> courses = new ArrayList<>();
        String apiUrl = basePath + "/kbcx/xskbcx_cxXsKb.html?gnmkdm=N2151";

        // 前端传了学期参数 → 只请求该学期
        if (requestedXnm != null && requestedXqm != null) {
            log.info("正方V5: 使用前端指定的学期 xnm={}, xqm={}", requestedXnm, requestedXqm);
            courses = tryFetchSemester(client, apiUrl, requestedXnm, requestedXqm);
            if (!courses.isEmpty()) {
                this.resolvedXnm = requestedXnm;
                this.resolvedXqm = requestedXqm;
            }
            return courses;
        }

        // 原逻辑：依次尝试最近的学期
        String[][] params = {{"2026", "3"}, {"2025", "12"}, {"2025", "3"}, {"2024", "12"}, {"2024", "3"}};
        for (String[] p : params) {
            courses = tryFetchSemester(client, apiUrl, p[0], p[1]);
            if (!courses.isEmpty()) {
                this.resolvedXnm = p[0];
                this.resolvedXqm = p[1];
                break;
            }
        }
        return courses;
    }

    private List<Course> tryFetchSemester(WebClient client, String apiUrl, String xnm, String xqm) {
        try {
            org.htmlunit.WebRequest req = new org.htmlunit.WebRequest(
                    new URL(apiUrl), org.htmlunit.HttpMethod.POST);
            req.setRequestBody("xnm=" + xnm + "&xqm=" + xqm + "&kzlx=ck&xsfs=0");
            req.setAdditionalHeader("Content-Type", "application/x-www-form-urlencoded;charset=UTF-8");

            org.htmlunit.Page resultPage = client.getPage(req);
            String response = resultPage.getWebResponse().getContentAsString();

            if (response.contains("kcmc") || response.contains("course") || response.contains("课程")) {
                log.info("正方V5: 课表API返回数据长度={} (xnm={}, xqm={})", response.length(), xnm, xqm);
                List<Course> courses = parseApiResponse(response);
                if (!courses.isEmpty()) {
                    return courses;
                }
            }
        } catch (Exception e) {
            log.warn("正方V5: API请求失败 xnm={}, xqm={}, {}", xnm, xqm, e.getMessage());
        }
        return new ArrayList<>();
    }

    private List<Course> parseApiResponse(String json) {
        List<Course> courses = new ArrayList<>();
        String[] items = json.split("\\},\\{");
        for (String item : items) {
            String name = extractJsonValue(item, "kcmc");
            if (name == null || name.isEmpty()) name = extractJsonValue(item, "courseName");
            if (name == null || name.isEmpty()) continue;

            Course course = new Course();
            course.setName(name);

            String teacher = extractJsonValue(item, "xm");
            if (teacher == null) teacher = extractJsonValue(item, "jsxm");
            if (teacher == null) teacher = extractJsonValue(item, "teacher");
            course.setTeacher(teacher);

            String room = extractJsonValue(item, "cdmc");
            if (room == null) room = extractJsonValue(item, "classroom");
            if (room == null) room = extractJsonValue(item, "jasm");
            course.setClassroom(room);

            String dayStr = extractJsonValue(item, "xqj");
            if (dayStr == null) dayStr = extractJsonValue(item, "dayOfWeek");
            try { course.setDayOfWeek(Integer.parseInt(dayStr)); } catch (Exception e) { course.setDayOfWeek(1); }

            String slotStr = extractJsonValue(item, "jcs");
            if (slotStr == null) slotStr = extractJsonValue(item, "startSection");
            if (slotStr != null) {
                String[] parts = slotStr.split("[-,\\s]+");
                try {
                    course.setStartSlot(Integer.parseInt(parts[0]));
                    course.setEndSlot(Integer.parseInt(parts[parts.length - 1]));
                } catch (Exception ignored) { course.setStartSlot(1); course.setEndSlot(2); }
            } else { course.setStartSlot(1); course.setEndSlot(2); }

            String weekStr = extractJsonValue(item, "zcd");
            if (weekStr == null) weekStr = extractJsonValue(item, "weeks");
            parseWeekRange(course, weekStr);

            if (course.getWeekType() == null) course.setWeekType(0);
            if (course.getStartWeek() == null) { course.setStartWeek(1); course.setEndWeek(16); }
            course.setColor("#1E90FF");
            System.out.println("===== V5课程: " + name);
            System.out.println("===== V5节次: startSlot=" + course.getStartSlot() + ", endSlot=" + course.getEndSlot());
            courses.add(course);
        }
        return courses;
    }

    // ===== HTML 课表解析 =====

    private List<Course> parseScheduleFromPage(HtmlPage page) {
        List<Course> courses = new ArrayList<>();
        @SuppressWarnings("unchecked")
        List<HtmlTable> tables = (List<HtmlTable>) (List<?>) page.getByXPath("//table");
        HtmlTable target = null;
        int max = 0;
        for (HtmlTable t : tables) {
            if (t.getRows().size() > max) { max = t.getRows().size(); target = t; }
        }
        if (target != null && target.getRows().size() > 1) {
            Pattern slotPattern = Pattern.compile("第?(\\d+)[-~至](\\d+)节?");
            for (int ri = 1; ri < target.getRows().size(); ri++) {
                List<HtmlTableCell> cells = target.getRows().get(ri).getCells();
                if (cells.isEmpty()) continue;

                String rowHeader = cells.get(0).asNormalizedText();
                int startSlot = ri * 2 + 1;
                int endSlot = ri * 2 + 2;
                Matcher sm = slotPattern.matcher(rowHeader);
                if (sm.find()) {
                    startSlot = Integer.parseInt(sm.group(1));
                    endSlot = Integer.parseInt(sm.group(2));
                }

                for (int ci = 1; ci < cells.size() && ci <= 7; ci++) {
                    String text = cells.get(ci).asNormalizedText();
                    if (text.isBlank() || text.equals(" ")) continue;
                    String[] lines = text.split("[\\n\\r]+");
                    if (lines.length < 2) continue;
                    Course c = new Course();
                    c.setName(lines[0].trim());
                    c.setDayOfWeek(ci);
                    c.setStartSlot(startSlot);
                    c.setEndSlot(endSlot);
                    c.setTeacher(lines.length > 1 ? lines[1].trim() : null);
                    c.setClassroom(lines.length > 2 ? lines[2].trim() : null);
                    for (String l : lines) {
                        if (l.contains("周")) parseWeekRange(c, l);
                    }
                    if (c.getStartWeek() == null) { c.setStartWeek(1); c.setEndWeek(16); }
                    if (c.getWeekType() == null) c.setWeekType(0);
                    c.setColor("#1E90FF");
                    courses.add(c);
                }
            }
        }
        return courses;
    }

    @Override
    public Semester parseSemester(HtmlPage page) throws Exception {
        // 优先：使用 API 解析出的 xnm/xqm
        if (resolvedXnm != null && resolvedXqm != null) {
            return buildSemesterFromParams(resolvedXnm, resolvedXqm);
        }
        // 回退：从 HTML 页面文本提取
        Semester s = extractSemesterFromText(page.asNormalizedText());
        if (!"未知学期".equals(s.getName())) {
            return s;
        }
        // 最后尝试：从页面 URL 参数提取（如 ?xnm=2025&xqm=12）
        String url = page.getUrl().toString();
        String urlXnm = extractUrlParam(url, "xnm");
        String urlXqm = extractUrlParam(url, "xqm");
        if (urlXnm != null && urlXqm != null) {
            return buildSemesterFromParams(urlXnm, urlXqm);
        }
        return s;
    }

    /**
     * 根据正方V5的学年(xnm)和学期(xqm)代码构建学期对象。
     * xqm="3" → 第一学期(秋季), xqm="12" → 第二学期(春季)
     */
    private Semester buildSemesterFromParams(String xnm, String xqm) {
        int year = Integer.parseInt(xnm);
        Semester s = new Semester();
        if ("3".equals(xqm)) {
            s.setName(year + "-" + (year + 1) + "学年第一学期");
            s.setStartDate(LocalDate.of(year, 9, 1));
            s.setEndDate(LocalDate.of(year + 1, 1, 15));
        } else if ("12".equals(xqm)) {
            s.setName(year + "-" + (year + 1) + "学年第二学期");
            s.setStartDate(LocalDate.of(year + 1, 2, 15));
            s.setEndDate(LocalDate.of(year + 1, 7, 5));
        } else {
            // 未知学期代码，仅填名称
            s.setName(year + "学年 xqm=" + xqm);
            s.setStartDate(LocalDate.of(year, 9, 1));
            s.setEndDate(LocalDate.of(year + 1, 7, 5));
        }
        log.info("正方V5: 解析学期: xnm={}, xqm={} → {}", xnm, xqm, s.getName());
        return s;
    }

    private String extractUrlParam(String url, String key) {
        Matcher m = Pattern.compile("[?&]" + key + "=([^&]*)").matcher(url);
        return m.find() ? m.group(1) : null;
    }

    // ===== 工具方法 =====

    private String extractCsrfToken(HtmlPage page) {
        try {
            DomElement el = page.getElementById("csrftoken");
            if (el != null) {
                String val = el.getAttribute("value");
                // 使用完整的 CSRF token（格式: "xxx,yyy"，服务器需要完整值）
                return val != null ? val : "";
            }
        } catch (Exception ignored) {}
        return "";
    }

    /** 还原 JSON 转义字符: \/ → /, \\ → \, \" → " */
    private String jsonUnescape(String s) {
        if (s == null) return null;
        return s.replace("\\/", "/").replace("\\\\", "\\").replace("\\\"", "\"");
    }

    private String extractJsonValue(String json, String key) {
        Matcher m = Pattern.compile("\"" + key + "\"\\s*:\\s*\"([^\"]*)\"").matcher(json);
        return m.find() ? m.group(1) : null;
    }

    private String urlEncode(String value) {
        try { return URLEncoder.encode(value, "UTF-8"); } catch (Exception e) { return value; }
    }

    private String extractBasePath(String fullUrl) {
        int idx = fullUrl.indexOf("/jwglxt");
        if (idx > 0) {
            return fullUrl.substring(0, idx + 7); // /jwglxt = 7 chars, exclude trailing slash
        }
        int thirdSlash = fullUrl.indexOf("/", fullUrl.indexOf("//") + 2);
        return thirdSlash > 0 ? fullUrl.substring(0, thirdSlash) : fullUrl;
    }
}

package com.classschedule.dto;

public class JwcImportRequest {

    /** 教务处网址 */
    private String jwcUrl;

    /** 学号（自动登录模式） */
    private String username;

    /** 密码（自动登录模式） */
    private String password;

    /** 验证码（自动登录模式） */
    private String captcha;

    /**
     * 手动登录后的 Cookie 字符串。
     * 格式："JSESSIONID=xxx; key=value; ..."
     * 提供此字段时跳过自动登录，直接使用 cookie 抓取课表。
     */
    private String cookies;

    /** 目标学期 ID（可选）。提供时直接保存到该学期；不提供时只解析返回，不保存。 */
    private Long semesterId;

    /** 正方V5 学年（可选，如 "2025"）。传入后只请求该学年的课表。 */
    private String xnm;

    /** 正方V5 学期代码（可选，"3"=第一学期，"12"=第二学期）。传入后只请求该学期的课表。 */
    private String xqm;

    /** 预览模式：true 时只解析不保存 */
    private Boolean preview;

    /** 开学日期（格式：YYYY-MM-DD） */
    private String startDate;

    public String getJwcUrl() { return jwcUrl; }
    public void setJwcUrl(String jwcUrl) { this.jwcUrl = jwcUrl; }
    public String getUsername() { return username; }
    public void setUsername(String username) { this.username = username; }
    public String getPassword() { return password; }
    public void setPassword(String password) { this.password = password; }
    public String getCaptcha() { return captcha; }
    public void setCaptcha(String captcha) { this.captcha = captcha; }
    public String getCookies() { return cookies; }
    public void setCookies(String cookies) { this.cookies = cookies; }
    public Long getSemesterId() { return semesterId; }
    public void setSemesterId(Long semesterId) { this.semesterId = semesterId; }
    public String getXnm() { return xnm; }
    public void setXnm(String xnm) { this.xnm = xnm; }
    public String getXqm() { return xqm; }
    public void setXqm(String xqm) { this.xqm = xqm; }
    public Boolean getPreview() { return preview; }
    public void setPreview(Boolean preview) { this.preview = preview; }
    public String getStartDate() { return startDate; }
    public void setStartDate(String startDate) { this.startDate = startDate; }
}

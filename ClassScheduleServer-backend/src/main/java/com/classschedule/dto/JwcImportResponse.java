package com.classschedule.dto;

/**
 * 教务处导入状态响应。
 * 当需要验证码时返回 captchaImage 和 needCaptcha=true；
 * 导入成功时返回 result。
 */
public class JwcImportResponse {

    private int code;
    private String message;

    /** 是否需要验证码 */
    private boolean needCaptcha;

    /** 验证码图片 (Base64) */
    private String captchaImage;

    /** 识别到的系统类型 */
    private String systemType;

    /** 导入结果（成功时填充，对应前端 data 字段） */
    private JwcImportResult data;

    public static JwcImportResponse needCaptcha(String captchaImage, String systemType) {
        JwcImportResponse r = new JwcImportResponse();
        r.code = 200;
        r.message = "需要验证码";
        r.needCaptcha = true;
        r.captchaImage = captchaImage;
        r.systemType = systemType;
        return r;
    }

    public static JwcImportResponse success(JwcImportResult data) {
        JwcImportResponse r = new JwcImportResponse();
        r.code = 200;
        r.message = "success";
        r.needCaptcha = false;
        r.data = data;
        return r;
    }

    public static JwcImportResponse error(int code, String message) {
        JwcImportResponse r = new JwcImportResponse();
        r.code = code;
        r.message = message;
        r.needCaptcha = false;
        return r;
    }

    public int getCode() { return code; }
    public void setCode(int code) { this.code = code; }
    public String getMessage() { return message; }
    public void setMessage(String message) { this.message = message; }
    public boolean isNeedCaptcha() { return needCaptcha; }
    public void setNeedCaptcha(boolean needCaptcha) { this.needCaptcha = needCaptcha; }
    public String getCaptchaImage() { return captchaImage; }
    public void setCaptchaImage(String captchaImage) { this.captchaImage = captchaImage; }
    public String getSystemType() { return systemType; }
    public void setSystemType(String systemType) { this.systemType = systemType; }
    public JwcImportResult getData() { return data; }
    public void setData(JwcImportResult data) { this.data = data; }
}

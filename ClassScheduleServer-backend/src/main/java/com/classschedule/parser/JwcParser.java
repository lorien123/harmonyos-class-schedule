package com.classschedule.parser;

import com.classschedule.entity.Course;
import com.classschedule.entity.Semester;
import org.htmlunit.WebClient;
import org.htmlunit.html.HtmlPage;

import java.util.List;

/**
 * 教务系统解析器接口。每种教务系统实现各自的登录和解析逻辑。
 */
public interface JwcParser {

    /** 判断当前解析器是否能处理该URL */
    boolean canHandle(String url);

    /** 系统类型名称 */
    String getSystemType();

    /**
     * 执行登录。
     * @return null 表示登录成功；返回 Base64 图片表示需要验证码
     * @throws Exception 登录失败
     */
    String login(WebClient client, HtmlPage page, String username, String password, String captcha) throws Exception;

    /** 检查当前页面是否需要验证码 */
    boolean needCaptcha(HtmlPage page);

    /** 获取验证码图片 (Base64 PNG) */
    String getCaptchaImage(WebClient client, HtmlPage page);

    /** 登录成功后导航到课表页面并解析 */
    List<Course> parseCourses(WebClient client, HtmlPage page) throws Exception;

    /** 解析学期信息 */
    Semester parseSemester(HtmlPage page) throws Exception;

    /** 设置目标学期参数（正方V5专用）。默认空实现。 */
    default void setRequestedSemester(String xnm, String xqm) {}
}

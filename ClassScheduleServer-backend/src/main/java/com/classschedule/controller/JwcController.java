package com.classschedule.controller;

import com.classschedule.dto.JwcImportRequest;
import com.classschedule.dto.JwcImportResponse;
import com.classschedule.entity.User;
import com.classschedule.service.JwcService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/jwc")
public class JwcController {

    private final JwcService jwcService;

    public JwcController(JwcService jwcService) {
        this.jwcService = jwcService;
    }

    private User requireLogin(HttpServletRequest request) {
        return (User) request.getAttribute("currentUser");
    }

    /**
     * 教务系统课表导入入口。
     * 首次调用不需 captcha；若教务系统需要验证码，返回 needCaptcha=true 及验证码图片。
     * 用户输入验证码后再次调用本接口（携带 captcha 字段）完成导入。
     */
    @PostMapping("/import")
    public JwcImportResponse doImport(@Valid @RequestBody JwcImportRequest req,
                                       HttpServletRequest request) {
        User user = requireLogin(request);
        if (user == null) {
            JwcImportResponse error = new JwcImportResponse();
            error.setCode(401);
            error.setMessage("未登录");
            return error;
        }
        return jwcService.startImport(req, user.getId());
    }

    /**
     * 提交验证码继续导入。
     * sessionId 由首次调用的 message 字段返回。
     */
    @PostMapping("/import/captcha")
    public JwcImportResponse submitCaptcha(@RequestParam String sessionId,
                                            @RequestParam String captcha) {
        return jwcService.continueImport(sessionId, captcha);
    }
}

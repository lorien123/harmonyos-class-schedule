package com.classschedule.controller;

import com.classschedule.dto.*;
import com.classschedule.entity.User;
import com.classschedule.service.ShareService;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/share")
public class ShareController {

    private final ShareService shareService;

    public ShareController(ShareService shareService) {
        this.shareService = shareService;
    }

    @PostMapping("/create")
    public ApiResponse<ShareResult> create(@RequestBody ShareCreateRequest request,
                                            HttpServletRequest httpRequest) {
        User user = (User) httpRequest.getAttribute("currentUser");
        if (user == null) return ApiResponse.error(401, "未登录");
        return shareService.create(user.getId(), request);
    }

    @GetMapping("/{code}")
    public ApiResponse<Map<String, Object>> getShare(@PathVariable String code) {
        return shareService.getShare(code);
    }

    @PostMapping("/import")
    public ApiResponse<Map<String, Object>> importShare(@RequestBody ShareImportRequest request,
                                                         HttpServletRequest httpRequest) {
        User user = (User) httpRequest.getAttribute("currentUser");
        if (user == null) return ApiResponse.error(401, "未登录");
        return shareService.importShare(user.getId(), request);
    }
}

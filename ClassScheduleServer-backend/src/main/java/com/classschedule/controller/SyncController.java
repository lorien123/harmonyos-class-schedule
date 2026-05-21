package com.classschedule.controller;

import com.classschedule.dto.ApiResponse;
import com.classschedule.dto.SyncData;
import com.classschedule.entity.User;
import com.classschedule.service.SyncService;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/sync")
public class SyncController {

    private final SyncService syncService;

    public SyncController(SyncService syncService) {
        this.syncService = syncService;
    }

    @GetMapping("/status")
    public ApiResponse<Map<String, Object>> getStatus(HttpServletRequest request) {
        User user = (User) request.getAttribute("currentUser");
        if (user == null) return ApiResponse.error(401, "未登录");
        return syncService.getStatus(user.getId());
    }

    @GetMapping("/pull")
    public ApiResponse<SyncData> pull(HttpServletRequest request) {
        User user = (User) request.getAttribute("currentUser");
        if (user == null) return ApiResponse.error(401, "未登录");
        return syncService.pull(user.getId());
    }
}

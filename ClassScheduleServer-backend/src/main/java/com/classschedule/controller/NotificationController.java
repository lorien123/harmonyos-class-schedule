package com.classschedule.controller;

import com.classschedule.dto.ApiResponse;
import com.classschedule.dto.NotificationScheduleRequest;
import com.classschedule.entity.Notification;
import com.classschedule.entity.User;
import com.classschedule.service.NotificationService;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/notification")
public class NotificationController {

    private final NotificationService notificationService;

    public NotificationController(NotificationService notificationService) {
        this.notificationService = notificationService;
    }

    @PostMapping("/schedule")
    public ApiResponse<Notification> schedule(@RequestBody NotificationScheduleRequest request,
                                               HttpServletRequest httpRequest) {
        User user = (User) httpRequest.getAttribute("currentUser");
        if (user == null) return ApiResponse.error(401, "未登录");
        return notificationService.schedule(user.getId(), request);
    }

    @GetMapping("/list")
    public ApiResponse<List<Notification>> list(HttpServletRequest httpRequest) {
        User user = (User) httpRequest.getAttribute("currentUser");
        if (user == null) return ApiResponse.error(401, "未登录");
        return notificationService.list(user.getId());
    }

    @DeleteMapping("/{id}")
    public ApiResponse<Void> cancel(@PathVariable Long id,
                                     HttpServletRequest httpRequest) {
        User user = (User) httpRequest.getAttribute("currentUser");
        if (user == null) return ApiResponse.error(401, "未登录");
        return notificationService.cancel(user.getId(), id);
    }
}

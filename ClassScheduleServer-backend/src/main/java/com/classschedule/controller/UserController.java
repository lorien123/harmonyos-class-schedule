package com.classschedule.controller;

import com.classschedule.dto.ApiResponse;
import com.classschedule.dto.UpdateUserInfoRequest;
import com.classschedule.entity.User;
import com.classschedule.service.UserService;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/user")
public class UserController {

    private final UserService userService;

    public UserController(UserService userService) {
        this.userService = userService;
    }

    @GetMapping("/info")
    public ApiResponse<User> getUserInfo(HttpServletRequest request) {
        User user = (User) request.getAttribute("currentUser");
        if (user == null) return ApiResponse.error(401, "未登录");
        return userService.getUserInfo(user.getId());
    }

    @PutMapping("/info")
    public ApiResponse<User> updateUserInfo(@RequestBody UpdateUserInfoRequest request,
                                             HttpServletRequest httpRequest) {
        User user = (User) httpRequest.getAttribute("currentUser");
        if (user == null) return ApiResponse.error(401, "未登录");
        return userService.updateUserInfo(user.getId(), request);
    }
}

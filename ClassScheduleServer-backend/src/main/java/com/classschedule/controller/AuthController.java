package com.classschedule.controller;

import com.classschedule.dto.*;
import com.classschedule.service.UserService;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api")
public class AuthController {

    private final UserService userService;

    public AuthController(UserService userService) {
        this.userService = userService;
    }

    @PostMapping("/user/login")
    public ApiResponse<LoginResult> login(@Valid @RequestBody LoginRequest request) {
        return userService.login(request);
    }

    @PostMapping("/user/register")
    public ApiResponse<LoginResult> register(@Valid @RequestBody RegisterRequest request) {
        return userService.register(request);
    }

    @PostMapping("/auth/huawei")
    public ApiResponse<LoginResult> huaweiLogin(@RequestBody HuaweiLoginRequest request) {
        return userService.huaweiLogin(request);
    }
}

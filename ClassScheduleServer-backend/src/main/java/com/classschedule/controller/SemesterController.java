package com.classschedule.controller;

import com.classschedule.dto.ApiResponse;
import com.classschedule.dto.SemesterDto;
import com.classschedule.entity.User;
import com.classschedule.service.SemesterService;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/semester")
public class SemesterController {

    private final SemesterService semesterService;

    public SemesterController(SemesterService semesterService) {
        this.semesterService = semesterService;
    }

    @GetMapping("/list")
    public ApiResponse<List<SemesterDto>> getList(HttpServletRequest request) {
        User user = (User) request.getAttribute("currentUser");
        if (user == null) return ApiResponse.error(401, "未登录");
        return semesterService.getList(user.getId());
    }

    @PostMapping
    public ApiResponse<SemesterDto> create(@RequestBody SemesterDto dto,
                                            HttpServletRequest request) {
        User user = (User) request.getAttribute("currentUser");
        if (user == null) return ApiResponse.error(401, "未登录");
        return semesterService.create(user.getId(), dto);
    }

    @PutMapping("/{id}/current")
    public ApiResponse<Void> setCurrent(@PathVariable Long id,
                                         HttpServletRequest request) {
        User user = (User) request.getAttribute("currentUser");
        if (user == null) return ApiResponse.error(401, "未登录");
        return semesterService.setCurrent(user.getId(), id);
    }

    @DeleteMapping("/{id}")
    public ApiResponse<Void> deleteSemester(@PathVariable Long id,
                                             HttpServletRequest request) {
        User user = (User) request.getAttribute("currentUser");
        if (user == null) return ApiResponse.error(401, "未登录");
        return semesterService.deleteSemester(user.getId(), id);
    }
}

package com.classschedule.controller;

import com.classschedule.dto.ApiResponse;
import com.classschedule.dto.BatchImportRequest;
import com.classschedule.dto.BatchImportResult;
import com.classschedule.entity.Course;
import com.classschedule.entity.User;
import com.classschedule.service.CourseService;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/course")
public class CourseController {

    private final CourseService courseService;

    public CourseController(CourseService courseService) {
        this.courseService = courseService;
    }

    private User requireLogin(HttpServletRequest request) {
        return (User) request.getAttribute("currentUser");
    }

    @GetMapping("/week")
    public ApiResponse<List<Course>> getWeeklyCourses(@RequestParam Integer week,
                                                       @RequestParam(required = false) Long semesterId,
                                                       HttpServletRequest request) {
        User user = requireLogin(request);
        if (user == null) return ApiResponse.error(401, "未登录");
        return courseService.getWeeklyCourses(user.getId(), semesterId, week);
    }

    @PostMapping
    public ApiResponse<Course> addCourse(@RequestBody Course course,
                                          HttpServletRequest request) {
        User user = requireLogin(request);
        if (user == null) return ApiResponse.error(401, "未登录");
        return courseService.addCourse(user.getId(), course);
    }

    @PutMapping("/{id}")
    public ApiResponse<Course> updateCourse(@PathVariable Long id,
                                             @RequestBody Course course,
                                             HttpServletRequest request) {
        User user = requireLogin(request);
        if (user == null) return ApiResponse.error(401, "未登录");
        return courseService.updateCourse(user.getId(), id, course);
    }

    @DeleteMapping("/{id}")
    public ApiResponse<Void> deleteCourse(@PathVariable Long id,
                                           HttpServletRequest request) {
        User user = requireLogin(request);
        if (user == null) return ApiResponse.error(401, "未登录");
        return courseService.deleteCourse(user.getId(), id);
    }

    @PostMapping("/batch")
    public ApiResponse<BatchImportResult> batchImport(@RequestBody BatchImportRequest batchRequest,
                                                       HttpServletRequest request) {
        User user = requireLogin(request);
        if (user == null) return ApiResponse.error(401, "未登录");
        return courseService.batchImport(user.getId(), batchRequest);
    }
}

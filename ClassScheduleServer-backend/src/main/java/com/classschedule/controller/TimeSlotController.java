package com.classschedule.controller;

import com.classschedule.dto.ApiResponse;
import com.classschedule.dto.TimeSlotDto;
import com.classschedule.entity.User;
import com.classschedule.service.TimeSlotService;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/timeslot")
public class TimeSlotController {

    private final TimeSlotService timeSlotService;

    public TimeSlotController(TimeSlotService timeSlotService) {
        this.timeSlotService = timeSlotService;
    }

    @GetMapping("/list")
    public ApiResponse<List<TimeSlotDto>> getTimeSlots(HttpServletRequest request) {
        User user = (User) request.getAttribute("currentUser");
        if (user == null) return ApiResponse.error(401, "未登录");
        return timeSlotService.getTimeSlots(user.getId());
    }

    @PutMapping
    public ApiResponse<List<TimeSlotDto>> saveTimeSlots(@RequestBody List<TimeSlotDto> dtos,
                                                         HttpServletRequest request) {
        User user = (User) request.getAttribute("currentUser");
        if (user == null) return ApiResponse.error(401, "未登录");
        return timeSlotService.saveTimeSlots(user.getId(), dtos);
    }
}

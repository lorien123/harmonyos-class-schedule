package com.classschedule.dto;

import java.util.List;

public class ShareCreateRequest {

    private Long semesterId;
    private List<Long> courseIds;

    public Long getSemesterId() { return semesterId; }
    public void setSemesterId(Long semesterId) { this.semesterId = semesterId; }
    public List<Long> getCourseIds() { return courseIds; }
    public void setCourseIds(List<Long> courseIds) { this.courseIds = courseIds; }
}
